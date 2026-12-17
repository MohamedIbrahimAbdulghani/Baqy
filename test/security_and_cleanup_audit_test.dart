// ignore_for_file: subtype_of_sealed_class
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/routing/app_router.dart';
import 'package:baqy/core/services/notification_service.dart';
import 'package:baqy/core/theme/app_theme.dart';
import 'package:baqy/features/auth/domain/models/account_status.dart';
import 'package:baqy/features/auth/domain/models/auth_delete_status.dart';
import 'package:baqy/features/auth/domain/models/auth_user.dart';
import 'package:baqy/features/auth/domain/models/google_reauth_status.dart';
import 'package:baqy/features/auth/domain/repositories/auth_repository.dart';
import 'package:baqy/features/auth/presentation/providers/auth_providers.dart';
import 'package:baqy/features/backup/data/datasources/backup_remote_data_source.dart';
import 'package:baqy/features/backup/data/datasources/firestore_backup_remote_data_source.dart';
import 'package:baqy/features/backup/data/repositories/backup_repository_impl.dart';
import 'package:baqy/features/backup/domain/models/backup_meta.dart';
import 'package:baqy/features/backup/presentation/controllers/backup_sync_controller.dart';
import 'package:baqy/features/backup/presentation/providers/backup_providers.dart';
import 'package:baqy/features/debts/domain/models/debt_item.dart';
import 'package:baqy/features/expenses/domain/models/month_remaining.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/features/reminders/domain/models/reminder_item.dart';
import 'package:baqy/l10n/app_localizations.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.userToReturn, this.onSignOut});

  AuthUser? userToReturn;
  Future<void> Function()? onSignOut;
  int signOutCalls = 0;

  @override
  AuthUser? get currentUser => userToReturn;

  @override
  Stream<AuthUser?> get authStateChanges => Stream.value(userToReturn);

  @override
  Future<AccountStatus> checkAccountStatus() async => AccountStatus.active;

  @override
  Future<AuthUser?> signInWithGoogle() async => userToReturn;

  @override
  Future<GoogleReauthStatus> reauthenticateWithGoogle() async =>
      GoogleReauthStatus.success;

  @override
  Future<AuthDeleteStatus> deleteCurrentAccount() async =>
      AuthDeleteStatus.success;

  @override
  Future<void> signOut() async {
    signOutCalls++;
    if (onSignOut != null) {
      await onSignOut!();
    }
    userToReturn = null;
  }
}

class _FakeNotificationService extends NotificationService {
  _FakeNotificationService() : super.test();

  @override
  Future<void> rescheduleReminders(List<ReminderItem> reminders) async {}

  @override
  Future<void> rescheduleDebts(List<DebtItem> debts) async {}
}

// ---------------------------------------------------------------------------
// In-memory FakeFirebaseFirestore to test real FirestoreBackupRemoteDataSource
// ---------------------------------------------------------------------------

class _FakeDocumentSnapshot extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  _FakeDocumentSnapshot(this._id, this._data);

  final String _id;
  final Map<String, dynamic>? _data;

  @override
  String get id => _id;

  @override
  bool get exists => _data != null;

  @override
  Map<String, dynamic>? data() =>
      _data == null ? null : Map<String, dynamic>.from(_data);
}

class _FakeDocumentReference extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _FakeDocumentReference(this._store, this._path);

  final Map<String, Map<String, dynamic>> _store;
  final String _path;

  @override
  String get path => _path;

  @override
  String get id => _path.split('/').last;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _FakeCollectionReference(_store, '$_path/$collectionPath');
  }

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async {
    return _FakeDocumentSnapshot(id, _store[_path]);
  }
}

class _FakeCollectionReference extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _FakeCollectionReference(this._store, this._path);

  final Map<String, Map<String, dynamic>> _store;
  final String _path;

  @override
  String get path => _path;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    final docId = path ?? 'auto_${_store.length}';
    return _FakeDocumentReference(_store, '$_path/$docId');
  }
}

class _FakeWriteBatch extends Fake implements WriteBatch {
  _FakeWriteBatch(this._store);

  final Map<String, Map<String, dynamic>> _store;
  final List<void Function()> _ops = [];

  @override
  void set<T>(
    DocumentReference<T> document,
    T data, [
    SetOptions? options,
  ]) {
    final map = Map<String, dynamic>.from(data as Map);
    _ops.add(() => _store[document.path] = map);
  }

  @override
  void delete(DocumentReference<Object?> document) {
    _ops.add(() => _store.remove(document.path));
  }

  @override
  Future<void> commit() async {
    for (final op in _ops) {
      op();
    }
  }
}

class _FakeFirebaseFirestore extends Fake implements FirebaseFirestore {
  final Map<String, Map<String, dynamic>> store = {};

  @override
  set settings(Settings settings) {}

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _FakeCollectionReference(store, collectionPath);
  }

  @override
  WriteBatch batch() => _FakeWriteBatch(store);
}

class _ControlledRestoreRemote implements BackupRemoteDataSource {
  _ControlledRestoreRemote({required this.getChunksCompleter});

  final Completer<List<Uint8List>> getChunksCompleter;
  int deleteCalls = 0;

  @override
  Future<BackupMeta?> getMeta(String uid) async => BackupMeta(
        schemaVersion: 12,
        chunkCount: 1,
        updatedAt: DateTime.utc(2026, 12, 1),
        tableCounts: const {'transactions': 1},
        contentHash: 'abc',
      );

  @override
  Future<List<Uint8List>> getChunks(String uid, int chunkCount) {
    return getChunksCompleter.future;
  }

  @override
  Stream<BackupMeta?> watchMeta(String uid) => const Stream.empty();

  @override
  Future<void> uploadBackup({
    required String uid,
    required BackupMeta meta,
    required List<Uint8List> chunks,
  }) async {}

  @override
  Future<void> deleteBackupStrict(String uid) => deleteBackup(uid);

  @override
  Future<void> deleteBackup(String uid) async {
    deleteCalls++;
  }

  @override
  Future<bool> cleanupLegacyMeta(String uid) async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Sign-out cleanup & ordering', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      authCheckOverride = null;
      isAccountSuspended = false;
      isCheckingAccountSecurity = false;
      isSigningOut = false;
      isSigningIn = false;
    });

    tearDown(() {
      authCheckOverride = null;
      isAccountSuspended = false;
      isCheckingAccountSecurity = false;
      isSigningOut = false;
      isSigningIn = false;
      appRouter.go('/');
    });

    test(
      'signOut clears only signed-out account sync/backup/widget prefs and preserves device app lock, other accounts, DB file, and cloud backup',
      () async {
        const uidA = 'uid_account_a';
        const uidB = 'uid_account_b';

        SharedPreferences.setMockInitialValues({
          // Account A sync/backup keys (should be removed)
          'backup_last_upload_time_$uidA': 1700000000000,
          'backup_last_content_hash_$uidA': 'hash_a',
          'backup_daily_date_$uidA': '2026-12-03',
          'backup_daily_count_$uidA': 4,
          'backup_has_unsynced_local_changes_$uidA': true,
          'backup_start_fresh_$uidA': false,
          'meta_cleaned_legacy_fields_$uidA': true,

          // Widget/shortcut settings (should be removed)
          'widget_recording_active': true,
          'shortcut_last_action': 'record_voice',
          'baqy_widget_prefs_pending': '/tmp/audio.m4a',
          'pending_widget_audio_path': '/tmp/audio2.m4a',

          // Account B keys (must remain)
          'backup_last_upload_time_$uidB': 1700000001000,
          'backup_last_content_hash_$uidB': 'hash_b',

          // Global device app lock keys (must remain untouched)
          'baqy_app_lock_enabled': true,
          'baqy_biometrics_enabled': true,
          'baqy_lock_on_exit_enabled': true,
          'baqy_security_failed_attempts': 1,
          'baqy_security_locked_until_ms': 999999999,

          // Global device settings & DB claiming & rollover/alerts (must remain)
          'app_theme_mode': 'dark',
          'app_locale': 'ar',
          'legacy_db_claimed_by': 'hash_of_a',
          'month_rollover_handled_${uidA}_2026-11': true,
          'budget_alert_sent_${uidA}_2026-12': true,
        });

        final tempDir = await Directory.systemTemp.createTemp('baqy_signout_');
        final fakeDbFile = File('${tempDir.path}/baqy_encrypted_a.sqlite');
        await fakeDbFile.writeAsString('encrypted-bytes');

        final db = AppDatabase(NativeDatabase.memory());
        final fakeRemote = _FakeFirebaseFirestore();
        fakeRemote.store['users/$uidA/backup/meta'] = {'chunkCount': 1};
        fakeRemote.store['users/$uidA/backup/chunk_0'] = {
          'data': Blob(Uint8List.fromList([1, 2, 3])),
        };

        final fakeAuth = _FakeAuthRepository(
          userToReturn: const AuthUser(uid: uidA, email: 'a@example.com'),
        );

        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
          ],
        );
        addTearDown(() async {
          container.dispose();
          if (tempDir.existsSync()) {
            await tempDir.delete(recursive: true);
          }
        });

        container.read(activeUserIdProvider.notifier).setUserId(uidA);
        container.read(activeDatabaseProvider.notifier).setDatabase(db);

        await container.read(authControllerProvider.notifier).signOut();

        final prefs = await SharedPreferences.getInstance();

        // Account A sync/backup keys cleared
        expect(prefs.containsKey('backup_last_upload_time_$uidA'), isFalse);
        expect(prefs.containsKey('backup_last_content_hash_$uidA'), isFalse);
        expect(prefs.containsKey('backup_daily_date_$uidA'), isFalse);
        expect(prefs.containsKey('backup_daily_count_$uidA'), isFalse);
        expect(
          prefs.containsKey('backup_has_unsynced_local_changes_$uidA'),
          isFalse,
        );
        expect(prefs.containsKey('backup_start_fresh_$uidA'), isFalse);
        expect(prefs.containsKey('meta_cleaned_legacy_fields_$uidA'), isFalse);

        // Widget/shortcut keys cleared
        expect(prefs.containsKey('widget_recording_active'), isFalse);
        expect(prefs.containsKey('shortcut_last_action'), isFalse);
        expect(prefs.containsKey('baqy_widget_prefs_pending'), isFalse);
        expect(prefs.containsKey('pending_widget_audio_path'), isFalse);

        // Account B preserved
        expect(prefs.getInt('backup_last_upload_time_$uidB'), 1700000001000);
        expect(prefs.getString('backup_last_content_hash_$uidB'), 'hash_b');

        // Global device app lock preserved
        expect(prefs.getBool('baqy_app_lock_enabled'), isTrue);
        expect(prefs.getBool('baqy_biometrics_enabled'), isTrue);
        expect(prefs.getBool('baqy_lock_on_exit_enabled'), isTrue);
        expect(prefs.getInt('baqy_security_failed_attempts'), 1);
        expect(prefs.getInt('baqy_security_locked_until_ms'), 999999999);

        // Global settings, DB file, and cloud backup preserved
        expect(prefs.getString('app_theme_mode'), 'dark');
        expect(prefs.getString('app_locale'), 'ar');
        expect(prefs.getString('legacy_db_claimed_by'), 'hash_of_a');
        expect(prefs.getBool('month_rollover_handled_${uidA}_2026-11'), isTrue);
        expect(prefs.getBool('budget_alert_sent_${uidA}_2026-12'), isTrue);
        expect(fakeDbFile.existsSync(), isTrue);
        expect(fakeRemote.store.containsKey('users/$uidA/backup/meta'), isTrue);
        expect(
          fakeRemote.store.containsKey('users/$uidA/backup/chunk_0'),
          isTrue,
        );
      },
    );

    testWidgets(
      'SettingsScreen sign-out awaits signOut() BEFORE navigating to /sign-in',
      (tester) async {
        final signOutCompleter = Completer<void>();
        var isAuthed = true;
        authCheckOverride = () => isAuthed;

        final fakeAuth = _FakeAuthRepository(
          userToReturn: const AuthUser(
            uid: 'uid_settings',
            displayName: 'Test User',
            email: 'test@example.com',
          ),
          onSignOut: () async {
            await signOutCompleter.future;
            isAuthed = false;
          },
        );
        final db = AppDatabase(NativeDatabase.memory());

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(fakeAuth),
              appDatabaseProvider.overrideWithValue(db),
              backupSyncControllerProvider.overrideWithValue(null),
              currentMonthRemainingProvider.overrideWith(
                (ref) async => const MonthRemaining(
                  budget: 1000000,
                  expenses: 100000,
                  income: 0,
                  goalSavings: 0,
                  monthMoney: 1000000,
                  remaining: 900000,
                  yearMonth: '2026-12',
                ),
              ),
            ],
            child: MaterialApp.router(
              routerConfig: appRouter,
              locale: const Locale('ar'),
              theme: AppTheme.lightTheme,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
            ),
          ),
        );

        appRouter.go('/settings');
        await tester.pumpAndSettle();

        expect(
          appRouter.routeInformationProvider.value.uri.path,
          equals('/settings'),
        );

        // Scroll to the logout card and tap it
        await tester.scrollUntilVisible(
          find.text('تسجيل الخروج'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('تسجيل الخروج'));
        await tester.pumpAndSettle();

        // Confirm dialog
        expect(find.text('تسجيل الخروج؟'), findsOneWidget);
        await tester.tap(find.text('تسجيل الخروج').last);
        await tester.pump();
        await tester.pump();

        // signOut has been invoked, but has NOT completed yet -> MUST STILL be on /settings!
        expect(fakeAuth.signOutCalls, equals(1));
        expect(
          appRouter.routeInformationProvider.value.uri.path,
          equals('/settings'),
        );

        // Complete signOut -> now router navigates to /sign-in
        signOutCompleter.complete();
        await tester.pumpAndSettle();

        expect(
          appRouter.routeInformationProvider.value.uri.path,
          equals('/sign-in'),
        );

        await db.close();
      },
    );
  });

  group('Cloud backup delete & shrinking upload cleanup', () {
    late _FakeFirebaseFirestore fakeFirestore;
    late FirestoreBackupRemoteDataSource remote;

    setUp(() {
      fakeFirestore = _FakeFirebaseFirestore();
      remote = FirestoreBackupRemoteDataSource(fakeFirestore, 'backup');
    });

    BackupMeta makeMeta(int chunkCount, {String hash = 'h1'}) => BackupMeta(
          schemaVersion: 12,
          chunkCount: chunkCount,
          updatedAt: DateTime.utc(2026, 12, 3),
          tableCounts: const {'transactions': 10},
          contentHash: hash,
        );

    List<Uint8List> makeChunks(int count) => List.generate(
          count,
          (i) => Uint8List.fromList([i % 255, (i + 1) % 255]),
        );

    test('deleteBackup removes meta and all chunks for 3 chunks', () async {
      const uid = 'uid_3';
      await remote.uploadBackup(
        uid: uid,
        meta: makeMeta(3),
        chunks: makeChunks(3),
      );
      expect(fakeFirestore.store.length, equals(4)); // meta + 3 chunks

      await remote.deleteBackup(uid);

      expect(fakeFirestore.store, isEmpty);
    });

    test('deleteBackup removes meta and all chunks for 25 chunks', () async {
      const uid = 'uid_25';
      await remote.uploadBackup(
        uid: uid,
        meta: makeMeta(25),
        chunks: makeChunks(25),
      );
      expect(fakeFirestore.store.length, equals(26)); // meta + 25 chunks

      await remote.deleteBackup(uid);

      expect(fakeFirestore.store, isEmpty);
    });

    test(
      'deleteBackup when meta is missing loops and deletes all 25 existing chunks',
      () async {
        const uid = 'uid_missing_meta';
        for (int i = 0; i < 25; i++) {
          fakeFirestore.store['users/$uid/backup/chunk_$i'] = {
            'data': Blob(Uint8List.fromList([i])),
          };
        }

        await remote.deleteBackup(uid);

        expect(fakeFirestore.store, isEmpty);
      },
    );

    test(
      'uploadBackup with shrinking chunk count (25 -> 3) cleans up all obsolete chunks',
      () async {
        const uid = 'uid_shrink';
        await remote.uploadBackup(
          uid: uid,
          meta: makeMeta(25, hash: 'h_25'),
          chunks: makeChunks(25),
        );
        expect(fakeFirestore.store.length, equals(26));

        await remote.uploadBackup(
          uid: uid,
          meta: makeMeta(3, hash: 'h_3'),
          chunks: makeChunks(3),
        );

        final activeKeys = fakeFirestore.store.keys
            .where((k) => !k.contains('/hist_'))
            .toList();
        expect(activeKeys.length, equals(4)); // meta + chunk_0..2
        expect(
          fakeFirestore.store['users/$uid/backup/meta']?['chunkCount'],
          equals(3),
        );
        for (int i = 0; i < 3; i++) {
          expect(
            fakeFirestore.store.containsKey('users/$uid/backup/chunk_$i'),
            isTrue,
          );
        }
        for (int i = 3; i < 25; i++) {
          expect(
            fakeFirestore.store.containsKey('users/$uid/backup/chunk_$i'),
            isFalse,
          );
        }
      },
    );

    test(
      'BackupRepositoryImpl.deleteCloudBackup never deletes while a restore is running',
      () async {
        SharedPreferences.setMockInitialValues({});
        NotificationService.testInstance = _FakeNotificationService();
        final db = AppDatabase(NativeDatabase.memory());
        final completer = Completer<List<Uint8List>>();
        final controlledRemote = _ControlledRestoreRemote(
          getChunksCompleter: completer,
        );
        final repo = BackupRepositoryImpl(controlledRemote);

        // Start restore without awaiting so _isRestoring stays true
        final restoreFuture = repo.restoreBackup(uid: 'uid_r', db: db);
        await Future<void>.delayed(Duration.zero);

        await repo.deleteCloudBackup('uid_r');
        expect(controlledRemote.deleteCalls, equals(0));

        // Finish restore cleanly (error expected because dummy empty chunks fail decompress)
        completer.complete([Uint8List(0)]);
        await expectLater(restoreFuture, throwsA(anything));

        // Once restore finished, deleteCloudBackup works normally
        await repo.deleteCloudBackup('uid_r');
        expect(controlledRemote.deleteCalls, equals(1));

        await db.close();
      },
    );

    test(
      'BackupSyncController.handleDataReset does not delete cloud backup while restore is running',
      () async {
        SharedPreferences.setMockInitialValues({});
        NotificationService.testInstance = _FakeNotificationService();
        final db = AppDatabase(NativeDatabase.memory());
        final completer = Completer<List<Uint8List>>();
        final controlledRemote = _ControlledRestoreRemote(
          getChunksCompleter: completer,
        );
        final repo = BackupRepositoryImpl(controlledRemote);

        final controller = BackupSyncController(
          repository: repo,
          db: db,
          uid: 'uid_sync',
          enablePolling: false,
        );

        // Trigger silent restore via handleRemoteMeta; it pauses on getChunks
        final meta = makeMeta(1, hash: 'incoming_hash');
        final handleFuture = controller.handleRemoteMeta(meta);
        await Future<void>.delayed(Duration.zero);
        expect(controller.isRestoring, isTrue);

        // Calling handleDataReset while restore is running must NOT call deleteBackup
        await controller.handleDataReset();
        expect(controlledRemote.deleteCalls, equals(0));

        completer.complete([Uint8List(0)]);
        await handleFuture;
        controller.dispose();
        await db.close();
      },
    );
  });
}
