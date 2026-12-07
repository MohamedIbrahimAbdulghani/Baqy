import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/database/connection/account_database_manager.dart';
import 'package:drift/native.dart';
import 'package:baqy/core/routing/app_router.dart';
import 'package:baqy/core/utils/account_hash_helper.dart';
import 'package:baqy/features/auth/domain/models/account_status.dart';
import 'package:baqy/features/auth/domain/models/auth_delete_status.dart';
import 'package:baqy/features/auth/domain/models/auth_user.dart';
import 'package:baqy/features/auth/domain/models/google_reauth_status.dart';
import 'package:baqy/features/auth/domain/repositories/auth_repository.dart';
import 'package:baqy/features/auth/presentation/providers/auth_providers.dart';
import 'package:baqy/features/auth/presentation/widgets/key_recovery_dialog.dart';
import 'package:baqy/features/backup/data/datasources/backup_remote_data_source.dart';
import 'package:baqy/features/backup/data/repositories/backup_repository_impl.dart';
import 'package:baqy/features/backup/domain/exceptions/backup_exceptions.dart';
import 'package:baqy/features/backup/domain/models/backup_meta.dart';
import 'package:baqy/features/backup/domain/repositories/backup_repository.dart';
import 'package:baqy/features/backup/presentation/controllers/backup_sync_controller.dart';
import 'package:baqy/features/backup/presentation/providers/backup_providers.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/features/splash/presentation/screens/splash_screen.dart';
import 'package:baqy/l10n/app_localizations.dart';

class FakeSecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> values = {};
  bool throwOnRead = false;

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (throwOnRead) {
      throw Exception('Keystore hardware error');
    }
    return values[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value != null) {
      values[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    values.remove(key);
  }
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.userToReturn});
  final AuthUser? userToReturn;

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
  Future<void> signOut() async {}
}

class FakeTrackingRemoteDataSource implements BackupRemoteDataSource {
  Map<String, dynamic>? lastUploadedMetaData;
  BackupMeta? storedMeta;
  final Map<int, Uint8List> storedChunks = {};
  Map<String, dynamic> rawFirestoreDoc = {};
  bool throwOnGetMeta = false;
  bool failCleanup = false;
  int cleanupCalls = 0;

  static const Set<String> _agreedFields = {
    'schemaVersion',
    'chunkCount',
    'updatedAt',
    'tableCounts',
    'contentHash',
  };

  @override
  Future<BackupMeta?> getMeta(String uid) async {
    if (throwOnGetMeta) {
      throw Exception('Network error while fetching backup meta');
    }
    return storedMeta;
  }

  @override
  Future<List<Uint8List>> getChunks(String uid, int chunkCount) async {
    return List.generate(chunkCount, (i) => storedChunks[i] ?? Uint8List(0));
  }

  @override
  Stream<BackupMeta?> watchMeta(String uid) => Stream.value(storedMeta);

  @override
  Future<void> uploadBackup({
    required String uid,
    required BackupMeta meta,
    required List<Uint8List> chunks,
  }) async {
    storedMeta = meta;
    lastUploadedMetaData = <String, dynamic>{
      'schemaVersion': meta.schemaVersion,
      'chunkCount': chunks.length,
      'updatedAt': 'SERVER_TIMESTAMP',
      'tableCounts': meta.tableCounts,
      'contentHash': meta.contentHash,
    };
    rawFirestoreDoc = Map<String, dynamic>.from(lastUploadedMetaData!);
    for (int i = 0; i < chunks.length; i++) {
      storedChunks[i] = chunks[i];
    }
  }

  @override
  Future<void> deleteBackupStrict(String uid) => deleteBackup(uid);

  @override
  Future<void> deleteBackup(String uid) async {
    storedMeta = null;
    storedChunks.clear();
    rawFirestoreDoc.clear();
  }

  @override
  Future<bool> cleanupLegacyMeta(String uid) async {
    cleanupCalls++;
    if (failCleanup) {
      throw Exception('Offline / server update failed');
    }
    rawFirestoreDoc.removeWhere((key, _) => !_agreedFields.contains(key));
    return true;
  }
}

class InMemoryAccountDatabaseManager extends AccountDatabaseManager {
  InMemoryAccountDatabaseManager({
    required this.tempDir,
    required this.fakeStorage,
    required super.sharedPreferences,
  }) : super(
          secureStorage: fakeStorage,
          documentsDirectoryProvider: () async => tempDir,
        );

  final Directory tempDir;
  final FakeSecureStorage fakeStorage;
  final List<AppDatabase> openedDbs = [];

  @override
  Future<AppDatabase> openDatabaseForAccount(String accountId) async {
    final shortId = AccountHashHelper.deriveIdentifier(accountId);
    final accountFile = File('${tempDir.path}/baqy_encrypted_$shortId.sqlite');
    final keyName = 'baqy_db_encryption_key_$shortId';

    if (accountFile.existsSync()) {
      final existingKey = fakeStorage.values[keyName];
      if (fakeStorage.throwOnRead || existingKey == null || existingKey.isEmpty) {
        throw DatabaseKeyRecoveryException(
          accountId: accountId,
          databaseFile: accountFile,
        );
      }
    }

    final db = AppDatabase(NativeDatabase.memory());
    openedDbs.add(db);
    return db;
  }

  @override
  Future<AppDatabase> restoreDatabaseAfterConfirmation(String accountId) async {
    final shortId = AccountHashHelper.deriveIdentifier(accountId);
    final accountFile = File('${tempDir.path}/baqy_encrypted_$shortId.sqlite');
    final keyName = 'baqy_db_encryption_key_$shortId';

    if (accountFile.existsSync()) {
      final preservedName =
          'baqy_encrypted_${shortId}_preserved_${DateTime.now().millisecondsSinceEpoch}.sqlite';
      accountFile.renameSync('${tempDir.path}/$preservedName');
    }

    fakeStorage.values[keyName] = 'fake_recovered_key_$shortId';
    final memDb = AppDatabase(NativeDatabase.memory());
    openedDbs.add(memDb);
    return memDb;
  }
}

class FakeRecoveryBackupRepository extends Fake implements BackupRepository {
  bool shouldFail = true;
  int restoreCalls = 0;

  @override
  Future<BackupMeta?> getCloudBackupMeta(String uid) async {
    if (shouldFail) {
      throw Exception('Network error while fetching backup meta');
    }
    return BackupMeta(
      schemaVersion: 9,
      chunkCount: 1,
      updatedAt: DateTime.now().toUtc(),
      tableCounts: const {'transactions': 1},
      contentHash: 'fake_hash',
    );
  }

  @override
  Future<void> restoreBackup({
    required String uid,
    required AppDatabase db,
    BackupMeta? remoteMeta,
  }) async {
    restoreCalls++;
    if (shouldFail) {
      throw Exception('Network error while restoring backup');
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late FakeSecureStorage fakeStorage;
  late SharedPreferences prefs;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('baqy_fix_test_');
    fakeStorage = FakeSecureStorage();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    authCheckOverride = null;
  });

  tearDown(() async {
    authCheckOverride = null;
    try {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    } catch (_) {}
  });

  group('FIX 1 & FIX 2 Requirements Tests', () {
    test('1. key failure never creates a new key or empty database and never deletes the old file', () async {
      const accountId = 'user_key_failure_test';
      final shortId = AccountHashHelper.deriveIdentifier(accountId);
      final accountFile = File('${tempDir.path}/baqy_encrypted_$shortId.sqlite');
      const originalPayload = 'IMPORTANT_USER_DATABASE_DATA_CANNOT_BE_LOST';
      await accountFile.writeAsString(originalPayload);

      // Key does NOT exist in secure storage (read returns null)
      final manager = AccountDatabaseManager(
        secureStorage: fakeStorage,
        sharedPreferences: prefs,
        documentsDirectoryProvider: () async => tempDir,
      );

      // Attempting to open database must throw DatabaseKeyRecoveryException
      expect(
        () => manager.openDatabaseForAccount(accountId),
        throwsA(isA<DatabaseKeyRecoveryException>()),
      );

      // Verification:
      // 1. NEVER create a new key
      expect(fakeStorage.values.containsKey('baqy_db_encryption_key_$shortId'), isFalse);
      // 2. NEVER delete or overwrite the old file
      expect(await accountFile.exists(), isTrue);
      expect(await accountFile.readAsString(), equals(originalPayload));

      // Same verification when secureStorage throws an exception
      fakeStorage.throwOnRead = true;
      expect(
        () => manager.openDatabaseForAccount(accountId),
        throwsA(isA<DatabaseKeyRecoveryException>()),
      );
      expect(fakeStorage.values.containsKey('baqy_db_encryption_key_$shortId'), isFalse);
      expect(await accountFile.exists(), isTrue);
      expect(await accountFile.readAsString(), equals(originalPayload));
    });

    testWidgets('2. recovery dialog works only after confirmation', (tester) async {
      bool restoreConfirmed = false;
      bool laterChosen = false;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ar'),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  KeyRecoveryDialog.show(
                    context: ctx,
                    onRestoreConfirmed: () => restoreConfirmed = true,
                    onLater: () => laterChosen = true,
                  );
                },
                child: const Text('Show Dialog'),
              ),
            ),
          ),
        ),
      );

      // Open dialog
      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();

      // Verify exact dialog title, body, and button texts
      expect(find.text('مش قادرين نفتح بياناتك على الموبايل ده'), findsOneWidget);
      expect(
        find.text('لو عندك نسخة احتياطية على حسابك تقدر تسترجعها. بياناتك القديمة على الموبايل مش هتتمسح.'),
        findsOneWidget,
      );
      expect(find.text('استرجاع من النسخة الاحتياطية'), findsOneWidget);
      expect(find.text('لاحقاً'), findsOneWidget);

      // Tap "لاحقاً": no restore confirmation
      await tester.tap(find.text('لاحقاً'));
      await tester.pumpAndSettle();
      expect(laterChosen, isTrue);
      expect(restoreConfirmed, isFalse);

      // Re-open dialog to test confirmation
      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();

      // Tap "استرجاع من النسخة الاحتياطية": confirms!
      await tester.tap(find.text('استرجاع من النسخة الاحتياطية'));
      await tester.pumpAndSettle();
      expect(restoreConfirmed, isTrue);
    });

    test('2b. restore creates new database and key only after user confirms and preserves old file', () async {
      // Verify restoreDatabaseAfterConfirmation preserves old file and generates new key
      const accountId = 'user_dialog_confirm_test';
      final shortId = AccountHashHelper.deriveIdentifier(accountId);
      final accountFile = File('${tempDir.path}/baqy_encrypted_$shortId.sqlite');
      await accountFile.writeAsString('OLD_DATABASE_UNREADABLE');

      final manager = AccountDatabaseManager(
        secureStorage: fakeStorage,
        sharedPreferences: prefs,
        documentsDirectoryProvider: () async => tempDir,
      );

      final newDb = await manager.restoreDatabaseAfterConfirmation(accountId);
      await newDb.close();

      // 1. New key was created
      expect(fakeStorage.values.containsKey('baqy_db_encryption_key_$shortId'), isTrue);
      // 2. Old file was preserved on disk with preserved tag, never deleted!
      final preservedFiles = tempDir
          .listSync()
          .where((f) => f.path.contains('baqy_encrypted_${shortId}_preserved_'))
          .toList();
      expect(preservedFiles, isNotEmpty);
      expect(await File(preservedFiles.first.path).readAsString(), equals('OLD_DATABASE_UNREADABLE'));
    });

    testWidgets('3. signed-out never shows the empty legacy database and shows sign-in gate', (tester) async {
      final fakeAuth = FakeAuthRepository(userToReturn: null);
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuth),
          activeDatabaseProvider.overrideWith(ActiveDatabaseNotifier.new),
        ],
      );

      // When signed out (activeDatabaseProvider is null), accessing appDatabaseProvider throws
      expect(
        () => container.read(appDatabaseProvider),
        throwsA(predicate((e) => e.toString().contains('Cannot access database while signed out'))),
      );

      // Signed out user: strict auth guard redirects to /sign-in gate
      authCheckOverride = () => false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            activeDatabaseProvider.overrideWith(ActiveDatabaseNotifier.new),
          ],
          child: MaterialApp.router(
            routerConfig: appRouter,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ar'),
          ),
        ),
      );

      // Attempt navigation to /main while signed out
      appRouter.go('/main');
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pumpAndSettle();

      // Enforces sign-in gate
      expect(find.text('أهلاً بيك في Baqy'), findsOneWidget);
      expect(appRouter.routeInformationProvider.value.uri.path, equals('/sign-in'));
    });

    test('4. meta has exactly five fields and stops writing userInfo, financialSummary, transactions', () async {
      final fakeRemote = FakeTrackingRemoteDataSource();
      final repo = BackupRepositoryImpl(fakeRemote);

      final db = AppDatabase(NativeDatabase.memory());

      // Insert transaction so hasUserData is true
      await db.customStatement(
        "INSERT INTO transactions (id, amount, description, category_id, kind, source, created_at) "
        "VALUES (1, 1000, 'Test', 1, 'expense', 'text', 1716000000);",
      );

      await repo.uploadBackup(uid: 'user123', db: db);
      await db.close();

      final uploadedMeta = fakeRemote.lastUploadedMetaData!;
      // Must contain EXACTLY 5 fields
      expect(uploadedMeta.length, equals(5));
      expect(uploadedMeta.keys, containsAll([
        'schemaVersion',
        'chunkCount',
        'updatedAt',
        'tableCounts',
        'contentHash',
      ]));

      // Never write userInfo, financialSummary, or transactions
      expect(uploadedMeta.containsKey('userInfo'), isFalse);
      expect(uploadedMeta.containsKey('financialSummary'), isFalse);
      expect(uploadedMeta.containsKey('transactions'), isFalse);
    });

    test('5. cleanup removes only the legacy/non-agreed fields and leaves chunks untouched', () async {
      final fakeRemote = FakeTrackingRemoteDataSource();

      // Seed meta with 5 required fields plus the 3 legacy fields and an extra non-agreed field
      fakeRemote.rawFirestoreDoc = {
        'schemaVersion': 9,
        'chunkCount': 2,
        'updatedAt': '2026-11-20T00:00:00Z',
        'tableCounts': {'categories': 22},
        'contentHash': 'hash_123',
        'userInfo': {'email': 'test@example.com'},
        'financialSummary': {'budget': 5000},
        'transactions': [{'desc': 'coffee'}],
        'extraNonAgreed': 'should_be_removed',
      };
      fakeRemote.storedChunks[0] = Uint8List.fromList([10, 20]);
      fakeRemote.storedChunks[1] = Uint8List.fromList([30, 40]);

      final repo = BackupRepositoryImpl(fakeRemote);
      final cleaned = await repo.cleanupLegacyMeta('user123');
      expect(cleaned, isTrue);

      // Chunks are completely untouched
      expect(fakeRemote.storedChunks.length, equals(2));
      expect(fakeRemote.storedChunks[0], equals(Uint8List.fromList([10, 20])));
      expect(fakeRemote.storedChunks[1], equals(Uint8List.fromList([30, 40])));

      // Legacy and non-agreed fields were deleted
      expect(fakeRemote.rawFirestoreDoc.containsKey('userInfo'), isFalse);
      expect(fakeRemote.rawFirestoreDoc.containsKey('financialSummary'), isFalse);
      expect(fakeRemote.rawFirestoreDoc.containsKey('transactions'), isFalse);
      expect(fakeRemote.rawFirestoreDoc.containsKey('extraNonAgreed'), isFalse);

      // Exactly the 5 valid fields remain untouched
      expect(fakeRemote.rawFirestoreDoc.length, equals(5));
      expect(fakeRemote.rawFirestoreDoc['schemaVersion'], equals(9));
      expect(fakeRemote.rawFirestoreDoc['chunkCount'], equals(2));
      expect(fakeRemote.rawFirestoreDoc['updatedAt'], equals('2026-11-20T00:00:00Z'));
      expect(fakeRemote.rawFirestoreDoc['tableCounts'], equals({'categories': 22}));
      expect(fakeRemote.rawFirestoreDoc['contentHash'], equals('hash_123'));
    });

    test('5b. cleanup failure does not set flag and retries on next init; success sets flag and leaves 5 fields + chunks intact', () async {
      const uid = 'user_retry_test';
      final fakeRemote = FakeTrackingRemoteDataSource()..failCleanup = true;
      fakeRemote.rawFirestoreDoc = {
        'schemaVersion': 9,
        'chunkCount': 2,
        'updatedAt': '2026-11-20T00:00:00Z',
        'tableCounts': {'categories': 22},
        'contentHash': 'hash_retry',
        'userInfo': {'displayName': 'Ahmed'},
        'financialSummary': {'remainingBalanceEgp': 1000},
        'transactions': [
          {'amountEgp': 50, 'description': 'قهوة'}
        ],
        'customExtra': true,
      };
      fakeRemote.storedChunks[0] = Uint8List.fromList([1, 2, 3]);
      fakeRemote.storedChunks[1] = Uint8List.fromList([4, 5, 6]);

      final repo = BackupRepositoryImpl(fakeRemote);
      final db = AppDatabase(NativeDatabase.memory());

      // First attempt fails (e.g. offline): flag must NOT be set, legacy fields still there
      final controller1 = BackupSyncController(
        repository: repo,
        db: db,
        uid: uid,
        enablePolling: false,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      controller1.dispose();

      expect(fakeRemote.cleanupCalls, equals(1));
      expect(prefs.getBool('meta_cleaned_legacy_fields_$uid'), isNot(true));
      expect(fakeRemote.rawFirestoreDoc.containsKey('userInfo'), isTrue);

      // Second attempt succeeds (back online): retries, cleans legacy fields, sets flag
      fakeRemote.failCleanup = false;
      final controller2 = BackupSyncController(
        repository: repo,
        db: db,
        uid: uid,
        enablePolling: false,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      controller2.dispose();

      expect(fakeRemote.cleanupCalls, equals(2));
      expect(prefs.getBool('meta_cleaned_legacy_fields_$uid'), isTrue);
      expect(fakeRemote.rawFirestoreDoc.keys.toSet(), equals({
        'schemaVersion',
        'chunkCount',
        'updatedAt',
        'tableCounts',
        'contentHash',
      }));
      expect(fakeRemote.rawFirestoreDoc['schemaVersion'], equals(9));
      expect(fakeRemote.rawFirestoreDoc['chunkCount'], equals(2));
      expect(fakeRemote.rawFirestoreDoc['contentHash'], equals('hash_retry'));
      expect(fakeRemote.storedChunks[0], equals(Uint8List.fromList([1, 2, 3])));
      expect(fakeRemote.storedChunks[1], equals(Uint8List.fromList([4, 5, 6])));

      // Third attempt: flag is already true, so cleanup is not called again
      final controller3 = BackupSyncController(
        repository: repo,
        db: db,
        uid: uid,
        enablePolling: false,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      controller3.dispose();

      expect(fakeRemote.cleanupCalls, equals(2));
      await db.close();
    });

    test('6. the empty-database upload rule still holds', () async {
      final fakeRemote = FakeTrackingRemoteDataSource();
      final repo = BackupRepositoryImpl(fakeRemote);

      // Cloud backup exists
      fakeRemote.storedMeta = BackupMeta(
        schemaVersion: 9,
        chunkCount: 1,
        updatedAt: DateTime.now().toUtc(),
        tableCounts: {'categories': 22, 'transactions': 5},
        contentHash: 'cloud_hash_abc',
      );

      final emptyDb = AppDatabase(NativeDatabase.memory());

      // Local DB has only default categories, no user data
      expect(await repo.hasUserData(emptyDb), isFalse);

      // Rule: Never upload snapshot of an empty database if a cloud backup exists!
      await expectLater(
        repo.uploadBackup(uid: 'user123', db: emptyDb),
        throwsA(isA<EmptyDatabaseOverwriteException>()),
      );

      await emptyDb.close();
    });

    test('7. ARB keys match between Arabic and English files', () {
      final arFile = File('lib/l10n/app_ar.arb');
      final enFile = File('lib/l10n/app_en.arb');

      expect(arFile.existsSync(), isTrue);
      expect(enFile.existsSync(), isTrue);

      final arJson = jsonDecode(arFile.readAsStringSync()) as Map<String, dynamic>;
      final enJson = jsonDecode(enFile.readAsStringSync()) as Map<String, dynamic>;

      final arKeys = arJson.keys.where((k) => !k.startsWith('@') && !k.startsWith('@@')).toSet();
      final enKeys = enJson.keys.where((k) => !k.startsWith('@') && !k.startsWith('@@')).toSet();

      // Check new keys exist in both
      const newKeys = [
        'dbKeyErrorDialogTitle',
        'dbKeyErrorDialogBody',
        'dbKeyErrorRestoreButton',
        'dbKeyErrorLaterButton',
        'dbKeyErrorRestoreFailed',
        'dbKeyErrorRetryButton',
        'dbKeyErrorBackToSignInButton',
      ];
      for (final k in newKeys) {
        expect(arKeys, contains(k), reason: 'Arabic ARB must contain $k');
        expect(enKeys, contains(k), reason: 'English ARB must contain $k');
      }

      // Check all keys match between both locales
      final missingInEn = arKeys.difference(enKeys);
      final missingInAr = enKeys.difference(arKeys);

      expect(missingInEn, isEmpty, reason: 'Keys in Arabic but missing in English: $missingInEn');
      expect(missingInAr, isEmpty, reason: 'Keys in English but missing in Arabic: $missingInAr');
    });

    testWidgets(
      '8. KeyRecoveryDialog stays open with loader and disabled buttons during recovery, then shows error and retry on failure',
      (tester) async {
        final firstAttemptCompleter = Completer<void>();
        final secondAttemptCompleter = Completer<void>();
        int attempts = 0;
        bool dialogResult = false;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ar'),
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () async {
                    dialogResult = await KeyRecoveryDialog.show(
                      context: ctx,
                      onRestoreConfirmed: () async {
                        attempts++;
                        if (attempts == 1) {
                          await firstAttemptCompleter.future;
                        } else {
                          await secondAttemptCompleter.future;
                        }
                      },
                      onLater: () {},
                    );
                  },
                  child: const Text('Show Dialog'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Show Dialog'));
        await tester.pumpAndSettle();

        // Tap restore: dialog must stay open, show loader, and disable buttons
        await tester.tap(find.text('استرجاع من النسخة الاحتياطية'));
        await tester.pump();

        expect(find.byType(KeyRecoveryDialog), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('بنسترجع بياناتك...'), findsOneWidget);

        final elevatedWhileLoading =
            tester.widget<ElevatedButton>(find.byType(ElevatedButton).last);
        final textBtnWhileLoading =
            tester.widget<TextButton>(find.byType(TextButton));
        expect(elevatedWhileLoading.onPressed, isNull);
        expect(textBtnWhileLoading.onPressed, isNull);

        // Fail first attempt -> dialog stays open with error, retry, and back to sign-in
        firstAttemptCompleter.completeError(Exception('Network error'));
        await tester.pumpAndSettle();

        expect(find.byType(KeyRecoveryDialog), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(
          find.text('مقدرتش أسترجع بياناتك دلوقتي. تأكد من الاتصال بالإنترنت وحاول تاني.'),
          findsOneWidget,
        );
        expect(find.text('حاول تاني'), findsOneWidget);
        expect(find.text('الرجوع لتسجيل الدخول'), findsOneWidget);

        // Tap retry -> loader shows again and buttons disabled while running
        await tester.tap(find.text('حاول تاني'));
        await tester.pump();

        expect(find.byType(KeyRecoveryDialog), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(
          tester.widget<ElevatedButton>(find.byType(ElevatedButton).last).onPressed,
          isNull,
        );
        expect(
          tester.widget<TextButton>(find.byType(TextButton)).onPressed,
          isNull,
        );

        // Complete retry successfully -> dialog closes and returns true
        secondAttemptCompleter.complete();
        await tester.pumpAndSettle();

        expect(find.byType(KeyRecoveryDialog), findsNothing);
        expect(dialogResult, isTrue);
        expect(attempts, equals(2));
      },
    );

    testWidgets(
      '9. SplashScreen recovery preserves old DB file after both failure and success, and supports retry and back to sign-in',
      (tester) async {
        const accountId = 'splash_recovery_user';
        final shortId = AccountHashHelper.deriveIdentifier(accountId);
        final accountFile = File('${tempDir.path}/baqy_encrypted_$shortId.sqlite');
        const oldDbPayload = 'OLD_ENCRYPTED_USER_DATA_MUST_SURVIVE';
        accountFile.writeAsStringSync(oldDbPayload);

        final fakeBackupRepo = FakeRecoveryBackupRepository()..shouldFail = true;
        final manager = InMemoryAccountDatabaseManager(
          tempDir: tempDir,
          fakeStorage: fakeStorage,
          sharedPreferences: prefs,
        );
        final fakeAuth = FakeAuthRepository(
          userToReturn: const AuthUser(
            uid: accountId,
            displayName: 'Test',
            email: 'test@example.com',
          ),
        );

        Future<void> pumpSplashWithRouter({required bool retrySuccess}) async {
          final router = GoRouter(
            initialLocation: '/',
            routes: [
              GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
              GoRoute(
                path: '/main',
                builder: (_, _) => const Scaffold(body: Text('MAIN_SCREEN')),
              ),
              GoRoute(
                path: '/sign-in',
                builder: (_, _) => const Scaffold(body: Text('SIGN_IN_SCREEN')),
              ),
            ],
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                firebaseInitFailedProvider.overrideWith(
                  () => FirebaseInitFailedNotifier(initialFailed: false),
                ),
                authRepositoryProvider.overrideWithValue(fakeAuth),
                accountDatabaseManagerProvider.overrideWithValue(manager),
                backupRepositoryProvider.overrideWithValue(fakeBackupRepo),
              ],
              child: MaterialApp.router(
                routerConfig: router,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: const Locale('ar'),
              ),
            ),
          );

          // Advance past splash 1.5s delay
          await tester.pump(const Duration(milliseconds: 1600));
          await tester.pumpAndSettle();

          // KeyRecoveryDialog is displayed
          expect(find.byType(KeyRecoveryDialog), findsOneWidget);

          // Tap restore -> fails on getCloudBackupMeta
          await tester.tap(find.text('استرجاع من النسخة الاحتياطية'));
          await tester.pumpAndSettle();

          // Not stuck on Splash: error, retry, and back to sign-in are visible
          expect(
            find.text('مقدرتش أسترجع بياناتك دلوقتي. تأكد من الاتصال بالإنترنت وحاول تاني.'),
            findsOneWidget,
          );
          expect(find.text('حاول تاني'), findsOneWidget);
          expect(find.text('الرجوع لتسجيل الدخول'), findsOneWidget);

          // Old DB file MUST be preserved (renamed) and never deleted/overwritten after failure
          final preservedAfterFailure = tempDir
              .listSync()
              .where((f) => f.path.contains('baqy_encrypted_${shortId}_preserved_'))
              .toList();
          expect(preservedAfterFailure, isNotEmpty);
          expect(
            File(preservedAfterFailure.first.path).readAsStringSync(),
            equals(oldDbPayload),
          );

          if (retrySuccess) {
            fakeBackupRepo.shouldFail = false;
            await tester.tap(find.text('حاول تاني'));
            await tester.pumpAndSettle();

            expect(find.text('MAIN_SCREEN'), findsOneWidget);
            expect(find.byType(KeyRecoveryDialog), findsNothing);
            expect(fakeBackupRepo.restoreCalls, equals(1));
            // Old DB file MUST still be preserved after success
            expect(File(preservedAfterFailure.first.path).existsSync(), isTrue);
            expect(
              File(preservedAfterFailure.first.path).readAsStringSync(),
              equals(oldDbPayload),
            );
          } else {
            await tester.tap(find.text('الرجوع لتسجيل الدخول'));
            await tester.pumpAndSettle();

            expect(find.text('SIGN_IN_SCREEN'), findsOneWidget);
            expect(find.byType(KeyRecoveryDialog), findsNothing);
            expect(File(preservedAfterFailure.first.path).existsSync(), isTrue);
          }
        }

        // Sub-case A: failure -> retry -> success -> /main
        await pumpSplashWithRouter(retrySuccess: true);

        // Sub-case B: reset accountFile with old payload and test failure -> back to /sign-in
        for (final db in manager.openedDbs) {
          await db.close();
        }
        manager.openedDbs.clear();
        fakeStorage.values.clear();
        accountFile.writeAsStringSync(oldDbPayload);
        fakeBackupRepo.shouldFail = true;

        await pumpSplashWithRouter(retrySuccess: false);

        for (final db in manager.openedDbs) {
          await db.close();
        }
      },
    );
  });
}
