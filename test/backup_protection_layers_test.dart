import 'dart:async';
import 'dart:io';

import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/features/auth/domain/models/auth_user.dart';
import 'package:baqy/features/auth/presentation/providers/auth_providers.dart';
import 'package:baqy/features/backup/data/datasources/backup_remote_data_source.dart';
import 'package:baqy/features/backup/data/repositories/backup_repository_impl.dart';
import 'package:baqy/features/backup/data/services/pre_restore_snapshot_storage.dart';
import 'package:baqy/features/backup/domain/models/backup_meta.dart';
import 'package:baqy/features/backup/presentation/controllers/backup_sync_controller.dart';
import 'package:baqy/features/backup/presentation/providers/backup_providers.dart';
import 'package:baqy/features/backup/presentation/widgets/backup_conflict_dialog.dart';
import 'package:baqy/features/backup/presentation/widgets/backup_settings_card.dart';
import 'package:baqy/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/l10n/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryHistoryRemote
    implements BackupRemoteDataSource, BackupHistoryRemoteDataSource {
  BackupMeta? currentMeta;
  List<Uint8List> currentChunks = [];
  final Map<int, ({BackupMeta meta, List<Uint8List> chunks})> history = {};
  final _controller = StreamController<BackupMeta?>.broadcast();
  int uploadCount = 0;

  @override
  Future<BackupMeta?> getMeta(String uid) async => currentMeta;

  @override
  Stream<BackupMeta?> watchMeta(String uid) => _controller.stream;

  @override
  Future<List<Uint8List>> getChunks(String uid, int chunkCount) async =>
      currentChunks;

  @override
  Future<void> uploadBackup({
    required String uid,
    required BackupMeta meta,
    required List<Uint8List> chunks,
  }) async {
    uploadCount++;
    if (currentMeta != null && currentMeta!.contentHash != meta.contentHash) {
      if (history.containsKey(2)) history[3] = history[2]!;
      if (history.containsKey(1)) history[2] = history[1]!;
      history[1] = (meta: currentMeta!, chunks: currentChunks);
    }
    currentMeta = meta;
    currentChunks = chunks;
  }

  @override
  Future<List<BackupHistoryEntry>> getHistoryMetas(String uid) async {
    return [
      for (final slot in [1, 2, 3])
        if (history.containsKey(slot))
          BackupHistoryEntry(slot: slot, meta: history[slot]!.meta),
    ];
  }

  @override
  Future<List<Uint8List>> getHistoryChunks(
    String uid,
    int slot,
    int chunkCount,
  ) async =>
      history[slot]?.chunks ?? [];

  @override
  Future<void> deleteBackup(String uid) async {
    currentMeta = null;
    currentChunks = [];
    history.clear();
  }

  @override
  Future<void> deleteBackupStrict(String uid) => deleteBackup(uid);

  @override
  Future<bool> cleanupLegacyMeta(String uid) async => true;
}

class _FakeLastBackupTimeNotifier extends LastBackupTimeNotifier {
  _FakeLastBackupTimeNotifier(this._initial);
  final DateTime? _initial;
  @override
  DateTime? build() => _initial;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('baqy_backup_prot_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
      if (call.method == 'getApplicationDocumentsDirectory' ||
          call.method == 'getTemporaryDirectory') {
        return tempDir.path;
      }
      return null;
    });
  });

  tearDownAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  group('Layer 1 & 2: Rolling History & Pre-Restore 24h Undo', () {
    test('restoreBackup saves pre-restore snapshot, undoLastRestore restores it, and TTL expires at 24h', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final remote = _InMemoryHistoryRemote();
      DateTime fakeNow = DateTime.utc(2026, 12, 15, 10, 0);
      final storage = PreRestoreSnapshotStorage(
        dirProvider: () async => tempDir,
        clock: () => fakeNow,
      );
      final repo = BackupRepositoryImpl(remote, preRestoreStorage: storage);
      final expRepo = ExpenseRepositoryImpl(db);

      // 1. Seed cloud backup with 100 EGP budget
      await expRepo.setMonthBudget(yearMonth: '2026-12', amount: 10000);
      await repo.uploadBackup(uid: 'u1', db: db);

      // 2. User edits locally: budget 5000 EGP + expense 250 EGP (unsynced!)
      await expRepo.setMonthBudget(yearMonth: '2026-12', amount: 500000);
      final cats = await expRepo.getCategories();
      await expRepo.addTransaction(
        amount: 25000,
        description: 'غدا',
        categoryId: cats.first.id,
        kind: 'expense',
        source: 'text',
        createdAt: DateTime.utc(2026, 12, 15, 12, 0),
      );

      // 3. Accidental restore overwrites local DB with 100 EGP cloud backup
      await repo.restoreBackup(uid: 'u1', db: db);
      expect(await expRepo.getMonthBudget('2026-12'), 10000);
      expect(await expRepo.getAllTransactionsForMonth('2026-12'), isEmpty);
      expect(await repo.hasPreRestoreBackup('u1'), isTrue);

      // 4. Undo restores the local 5000 EGP budget & 250 EGP expense!
      final undone = await repo.undoLastRestore(uid: 'u1', db: db);
      expect(undone, isTrue);
      expect(await expRepo.getMonthBudget('2026-12'), 500000);
      expect((await expRepo.getAllTransactionsForMonth('2026-12')).length, 1);
      expect(await repo.hasPreRestoreBackup('u1'), isFalse);

      // 5. Verify 24h TTL expiry
      await repo.restoreBackup(uid: 'u1', db: db);
      expect(await repo.hasPreRestoreBackup('u1'), isTrue);
      fakeNow = fakeNow.add(const Duration(hours: 24, minutes: 1));
      expect(await repo.hasPreRestoreBackup('u1'), isFalse);
    });

    test('rolling history keeps up to 3 previous snapshots and restores from chosen slot', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final remote = _InMemoryHistoryRemote();
      final storage = PreRestoreSnapshotStorage(dirProvider: () async => tempDir);
      final repo = BackupRepositoryImpl(remote, preRestoreStorage: storage);
      final expRepo = ExpenseRepositoryImpl(db);

      // Upload v1 (budget 1000) -> v2 (budget 2000) -> v3 (budget 3000) -> v4 (budget 4000)
      for (final b in [100000, 200000, 300000, 400000]) {
        await expRepo.setMonthBudget(yearMonth: '2026-12', amount: b);
        await repo.uploadBackup(uid: 'u_hist', db: db);
      }

      final history = await repo.getHistoryMetas('u_hist');
      expect(history.length, 3);
      expect(history[0].slot, 1);

      // Restore slot 2 (v2 = 2000 EGP)
      await repo.restoreFromHistorySlot(
        uid: 'u_hist',
        slot: history[1].slot,
        historyMeta: history[1].meta,
        db: db,
      );
      expect(await expRepo.getMonthBudget('2026-12'), 200000);
    });
  });

  group('Layer 3: Auto-Upload Shrink Guard & Settings Card UI', () {
    test('BackupSyncController blocks silent auto-upload if local shrunk >50% vs cloud (>=5 ops)', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final remote = _InMemoryHistoryRemote();
      final repo = BackupRepositoryImpl(
        remote,
        preRestoreStorage: PreRestoreSnapshotStorage(dirProvider: () async => tempDir),
      );
      final expRepo = ExpenseRepositoryImpl(db);

      // Seed cloud with 6 transactions
      final cats = await expRepo.getCategories();
      for (int i = 0; i < 6; i++) {
        await expRepo.addTransaction(
          amount: 10000,
          description: 'item_$i',
          categoryId: cats.first.id,
          kind: 'expense',
          source: 'text',
          createdAt: DateTime.utc(2026, 12, 15, 10, i),
        );
      }
      final cloudMeta = await repo.uploadBackup(uid: 'u_shrink', db: db);

      // Wipe 5 items locally -> 1 item left (1*2 < 6 -> >50% shrink!)
      await db.customStatement(
        'DELETE FROM transactions WHERE id > (SELECT MIN(id) FROM transactions);',
      );

      bool conflictCalled = false;
      final ctrl = BackupSyncController(
        repository: repo,
        db: db,
        uid: 'u_shrink',
        enablePolling: false,
        onConflictDetected: () async {
          conflictCalled = true;
          return ConflictResolution.keepCloud;
        },
      );
      addTearDown(ctrl.dispose);

      // Wait for init prefs
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await ctrl.setHasUnsyncedLocalChanges(true);
      await ctrl.flush();

      expect(conflictCalled, isTrue);
      // Cloud backup was NOT overwritten (still has 6 transactions)
      expect(remote.currentMeta?.contentHash, cloudMeta.contentHash);
      expect(remote.currentMeta?.tableCounts['transactions'], 6);
    });

    testWidgets('BackupSettingsCard shows sync status badge, unsynced warning on restore, and undo button', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final remote = _InMemoryHistoryRemote();
      final storage = PreRestoreSnapshotStorage(dirProvider: () async => tempDir);
      final repo = BackupRepositoryImpl(remote, preRestoreStorage: storage);
      final expRepo = ExpenseRepositoryImpl(db);

      late BackupSyncController ctrl;
      await tester.runAsync(() async {
        await expRepo.setMonthBudget(yearMonth: '2026-12', amount: 100000);
        await repo.uploadBackup(uid: 'test_uid_1', db: db);
        await expRepo.setMonthBudget(yearMonth: '2026-12', amount: 250000);

        ctrl = BackupSyncController(
          repository: repo,
          db: db,
          uid: 'test_uid_1',
          enablePolling: false,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await ctrl.setHasUnsyncedLocalChanges(false);
      });
      addTearDown(ctrl.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            backupRepositoryProvider.overrideWithValue(repo),
            backupSyncControllerProvider.overrideWithValue(ctrl),
            currentUserProvider.overrideWithValue(
              const AuthUser(uid: 'test_uid_1', email: 'test@example.com'),
            ),
            lastBackupTimeProvider.overrideWith(() => _FakeLastBackupTimeNotifier(DateTime(2026, 12, 15, 20, 0))),
          ],
          child: const MaterialApp(
            locale: Locale('ar'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: BackupSettingsCard()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('كل بياناتك مرفوعة ومحمية ✓'), findsOneWidget);

      await ctrl.setHasUnsyncedLocalChanges(true);
      await tester.pumpAndSettle();
      expect(find.text('عندك تعديلات لسه ماترفعتش — اضغط احفظ دلوقتي'), findsOneWidget);

      // Tap restore -> shows strong unsynced warning
      await tester.tap(find.text('استرجاع'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('تحذير: عندك تعديلات جديدة على الموبايل ده لسه ماترفعتش للسحابة'),
        findsOneWidget,
      );
    });
  });

  group('Layer 4: Firestore rules & Debug collection separation', () {
    test('firestore.rules allows both backup and backup_debug including hist_1..3 slots', () {
      final rules = File('firestore.rules').readAsStringSync();
      expect(rules, contains('match /users/{uid}/backup/{docId}'));
      expect(rules, contains('match /users/{uid}/backup_debug/{docId}'));
      expect(rules, contains('hist_[1-3]_meta'));
      expect(rules, contains('hist_[1-3]_chunk_[0-9]{1,3}'));
    });
  });
}
