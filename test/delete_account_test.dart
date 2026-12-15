import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:baqy/core/database/connection/account_database_manager.dart';
import 'package:baqy/core/services/notification_service.dart';
import 'package:baqy/features/auth/data/services/local_data_wiper.dart';
import 'package:baqy/features/auth/domain/models/account_status.dart';
import 'package:baqy/features/auth/domain/models/auth_delete_status.dart';
import 'package:baqy/features/auth/domain/models/auth_user.dart';
import 'package:baqy/features/auth/domain/models/delete_account_result.dart';
import 'package:baqy/features/auth/domain/models/google_reauth_status.dart';
import 'package:baqy/features/auth/domain/repositories/auth_repository.dart';
import 'package:baqy/features/auth/domain/usecases/delete_account_usecase.dart';
import 'package:baqy/features/auth/presentation/providers/auth_providers.dart';
import 'package:baqy/features/backup/domain/repositories/backup_repository.dart';
import 'package:baqy/features/expenses/domain/models/month_remaining.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/features/security/domain/models/security_settings.dart';
import 'package:baqy/features/security/domain/repositories/security_repository.dart';
import 'package:baqy/features/security/presentation/providers/security_providers.dart';
import 'package:baqy/features/settings/presentation/screens/settings_screen.dart';
import 'package:baqy/features/settings/presentation/widgets/delete_account_dialog.dart';
import 'package:baqy/l10n/app_localizations.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({
    this.reauthStatus = GoogleReauthStatus.success,
    List<AuthDeleteStatus>? deleteSequence,
  })  : user = const AuthUser(
          uid: 'uid_1',
          displayName: 'Test User',
          email: 'user@example.com',
        ),
        deleteSequence = deleteSequence ?? [AuthDeleteStatus.success];

  AuthUser? user;
  GoogleReauthStatus reauthStatus;
  final List<AuthDeleteStatus> deleteSequence;

  int reauthCalls = 0;
  int deleteCalls = 0;
  int signOutCalls = 0;

  @override
  Stream<AuthUser?> get authStateChanges => Stream.value(user);

  @override
  AuthUser? get currentUser => user;

  @override
  Future<AuthUser?> signInWithGoogle() async => user;

  @override
  Future<GoogleReauthStatus> reauthenticateWithGoogle() async {
    reauthCalls++;
    return reauthStatus;
  }

  @override
  Future<AuthDeleteStatus> deleteCurrentAccount() async {
    deleteCalls++;
    final idx = deleteCalls - 1;
    if (idx < deleteSequence.length) {
      return deleteSequence[idx];
    }
    return deleteSequence.last;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    user = null;
  }

  @override
  Future<AccountStatus> checkAccountStatus() async => AccountStatus.active;
}

class _FakeBackupRepository extends Fake implements BackupRepository {
  _FakeBackupRepository({
    this.failStrictDelete = false,
    this.cloudBackupExists = true,
  });

  bool failStrictDelete;
  bool cloudBackupExists;
  int strictDeleteCalls = 0;

  @override
  Future<void> deleteCloudBackupStrict(String uid) async {
    strictDeleteCalls++;
    if (failStrictDelete) {
      throw Exception('Firestore unavailable');
    }
    cloudBackupExists = false;
  }

  @override
  Future<void> deleteCloudBackup(String uid) async {
    cloudBackupExists = false;
  }

  @override
  Future<bool> cleanupLegacyMeta(String uid) async => true;
}

class _FakeSecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> data = {
    'baqy_user_passcode_hash': 'hash_val',
    'baqy_user_passcode_salt': 'salt_val',
    'baqy_security_failed_attempts': '2',
    'baqy_security_locked_until_ms': '123456',
    'baqy_db_encryption_key_abc': 'secret_db_key',
  };

  bool deleteAllCalled = false;

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    deleteAllCalled = true;
    data.clear();
  }
}

class _FakeNotificationService extends NotificationService {
  _FakeNotificationService() : super.test();
  int cancelAllCalls = 0;

  @override
  Future<void> cancelAllNotifications() async {
    cancelAllCalls++;
  }
}

class _FakeSecurityRepo extends Fake implements SecurityRepository {
  @override
  bool get isAppLockEnabledSync => false;

  @override
  bool get isBiometricPromptActive => false;

  @override
  Future<SecuritySettings> getSettings() async => const SecuritySettings();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('DeleteAccountUseCase Unit Tests', () {
    test('offline changes nothing', () async {
      final authRepo = _FakeAuthRepository();
      final backupRepo = _FakeBackupRepository();
      var stopCalls = 0;
      var wipeCalls = 0;

      final useCase = DeleteAccountUseCase(
        authRepository: authRepo,
        backupRepository: backupRepo,
        isOnline: () async => false,
        stopAutoBackupAndCloseDb: () async => stopCalls++,
        wipeLocalData: () async => wipeCalls++,
      );

      final result = await useCase.execute();

      expect(result.status, equals(DeleteAccountStatus.offline));
      expect(authRepo.reauthCalls, equals(0));
      expect(backupRepo.strictDeleteCalls, equals(0));
      expect(authRepo.deleteCalls, equals(0));
      expect(stopCalls, equals(0));
      expect(wipeCalls, equals(0));
      expect(authRepo.signOutCalls, equals(0));
    });

    test('cancelled or different-account re-auth changes nothing', () async {
      for (final status in [
        GoogleReauthStatus.cancelled,
        GoogleReauthStatus.accountMismatch,
        GoogleReauthStatus.failed,
      ]) {
        final authRepo = _FakeAuthRepository(reauthStatus: status);
        final backupRepo = _FakeBackupRepository();
        var stopCalls = 0;
        var wipeCalls = 0;

        final useCase = DeleteAccountUseCase(
          authRepository: authRepo,
          backupRepository: backupRepo,
          isOnline: () async => true,
          stopAutoBackupAndCloseDb: () async => stopCalls++,
          wipeLocalData: () async => wipeCalls++,
        );

        final result = await useCase.execute();

        expect(result.isSuccess, isFalse);
        expect(authRepo.reauthCalls, equals(1));
        expect(backupRepo.strictDeleteCalls, equals(0));
        expect(backupRepo.cloudBackupExists, isTrue);
        expect(authRepo.deleteCalls, equals(0));
        expect(stopCalls, equals(0));
        expect(wipeCalls, equals(0));
        expect(authRepo.signOutCalls, equals(0));
      }
    });

    test('backup deletion failure stops before Auth deletion and local wipe', () async {
      final authRepo = _FakeAuthRepository();
      final backupRepo = _FakeBackupRepository(failStrictDelete: true);
      var stopCalls = 0;
      var wipeCalls = 0;

      final useCase = DeleteAccountUseCase(
        authRepository: authRepo,
        backupRepository: backupRepo,
        isOnline: () async => true,
        stopAutoBackupAndCloseDb: () async => stopCalls++,
        wipeLocalData: () async => wipeCalls++,
      );

      final result = await useCase.execute();

      expect(result.status, equals(DeleteAccountStatus.backupDeletionFailed));
      expect(result.canRetry, isTrue);
      expect(backupRepo.strictDeleteCalls, equals(1));
      expect(authRepo.deleteCalls, equals(0));
      expect(stopCalls, equals(0));
      expect(wipeCalls, equals(0));
      expect(authRepo.signOutCalls, equals(0));
    });

    test('Auth deletion failure stops before local wipe and supports retry when backup is already deleted', () async {
      final authRepo = _FakeAuthRepository(
        deleteSequence: [AuthDeleteStatus.failed, AuthDeleteStatus.success],
      );
      final backupRepo = _FakeBackupRepository(cloudBackupExists: true);
      var stopCalls = 0;
      var wipeCalls = 0;

      final useCase = DeleteAccountUseCase(
        authRepository: authRepo,
        backupRepository: backupRepo,
        isOnline: () async => true,
        stopAutoBackupAndCloseDb: () async => stopCalls++,
        wipeLocalData: () async => wipeCalls++,
      );

      // 1st attempt: backup deleted, Auth fails -> stop before local wipe
      final firstResult = await useCase.execute();
      expect(firstResult.status, equals(DeleteAccountStatus.authDeletionFailed));
      expect(firstResult.canRetry, isTrue);
      expect(backupRepo.cloudBackupExists, isFalse);
      expect(stopCalls, equals(0));
      expect(wipeCalls, equals(0));
      expect(authRepo.signOutCalls, equals(0));

      // Retry: backup is already gone, succeeds safely, then wipes & signs out
      final retryResult = await useCase.execute();
      expect(retryResult.status, equals(DeleteAccountStatus.success));
      expect(stopCalls, equals(1));
      expect(wipeCalls, equals(1));
      expect(authRepo.signOutCalls, equals(1));
    });

    test('requires-recent-login does not trigger a second re-auth prompt', () async {
      final authRepo = _FakeAuthRepository(
        deleteSequence: [
          AuthDeleteStatus.requiresRecentLogin,
          AuthDeleteStatus.success,
        ],
      );
      final backupRepo = _FakeBackupRepository();
      var wipeCalls = 0;

      final useCase = DeleteAccountUseCase(
        authRepository: authRepo,
        backupRepository: backupRepo,
        isOnline: () async => true,
        stopAutoBackupAndCloseDb: () async {},
        wipeLocalData: () async => wipeCalls++,
      );

      final result = await useCase.execute();

      expect(result.status, equals(DeleteAccountStatus.authDeletionFailed));
      expect(result.canRetry, isTrue);
      expect(authRepo.reauthCalls, equals(1));
      expect(authRepo.deleteCalls, equals(1));
      expect(wipeCalls, equals(0));
    });

    test('auto-backup listener is stopped BEFORE local wipe on full success', () async {
      final authRepo = _FakeAuthRepository();
      final backupRepo = _FakeBackupRepository();
      final events = <String>[];

      final useCase = DeleteAccountUseCase(
        authRepository: authRepo,
        backupRepository: backupRepo,
        isOnline: () async {
          events.add('check_online');
          return true;
        },
        stopAutoBackupAndCloseDb: () async {
          events.add('stop_backup_and_close_db');
        },
        wipeLocalData: () async {
          events.add('wipe_local');
        },
      );

      final result = await useCase.execute();

      expect(result.status, equals(DeleteAccountStatus.success));
      expect(events, equals(['check_online', 'stop_backup_and_close_db', 'wipe_local']));
      expect(authRepo.signOutCalls, equals(1));
    });
  });

  group('LocalDataWiper Unit Tests', () {
    test('wipes DB files, SecureStorage, SharedPreferences, notifications, widget data, and temp audio', () async {
      final docsDir = await Directory.systemTemp.createTemp('baqy_docs_test_');
      final tempDir = await Directory.systemTemp.createTemp('baqy_temp_test_');
      addTearDown(() async {
        if (await docsDir.exists()) await docsDir.delete(recursive: true);
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final dbFile = File('${docsDir.path}/baqy_encrypted_user1.sqlite');
      final walFile = File('${docsDir.path}/baqy_encrypted_user1.sqlite-wal');
      await dbFile.writeAsString('encrypted_db');
      await walFile.writeAsString('wal');

      final voiceTemp = File('${tempDir.path}/baqy_voice_123.m4a');
      final widgetTemp = File('${tempDir.path}/baqy_widget_rec_456.m4a');
      final pointerTemp = File('${tempDir.path}/baqy_pending_audio_path.txt');
      await voiceTemp.writeAsString('audio');
      await widgetTemp.writeAsString('audio');
      await pointerTemp.writeAsString(voiceTemp.path);

      final fakeStorage = _FakeSecureStorage();
      SharedPreferences.setMockInitialValues({
        'app_locale': 'ar',
        'baqy_app_lock_enabled': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final fakeNotif = _FakeNotificationService();
      var widgetClearCalls = 0;

      final dbManager = AccountDatabaseManager(
        secureStorage: fakeStorage,
        sharedPreferences: prefs,
        documentsDirectoryProvider: () async => docsDir,
      );

      final wiper = LocalDataWiper(
        databaseManager: dbManager,
        secureStorage: fakeStorage,
        notificationService: fakeNotif,
        prefsProvider: () async => prefs,
        tempDirProvider: () async => tempDir,
        clearWidgetPendingAudio: () async => widgetClearCalls++,
      );

      await wiper.wipeAll();

      expect(await dbFile.exists(), isFalse);
      expect(await walFile.exists(), isFalse);
      expect(fakeStorage.deleteAllCalled, isTrue);
      expect(fakeStorage.data, isEmpty);
      expect(prefs.getKeys(), isEmpty);
      expect(fakeNotif.cancelAllCalls, equals(1));
      expect(widgetClearCalls, equals(1));
      expect(await voiceTemp.exists(), isFalse);
      expect(await widgetTemp.exists(), isFalse);
      expect(await pointerTemp.exists(), isFalse);
    });
  });

  group('Delete Account UI & Navigation Tests', () {
    testWidgets('confirm button stays disabled until "حذف" is typed, and navigates to /sign-in on success', (tester) async {
      final authRepo = _FakeAuthRepository();
      final backupRepo = _FakeBackupRepository();
      var wiped = false;
      var stopped = false;

      final useCase = DeleteAccountUseCase(
        authRepository: authRepo,
        backupRepository: backupRepo,
        isOnline: () async => true,
        stopAutoBackupAndCloseDb: () async => stopped = true,
        wipeLocalData: () async => wiped = true,
      );

      final router = GoRouter(
        initialLocation: '/settings',
        routes: [
          GoRoute(
            path: '/settings',
            builder: (_, _) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/sign-in',
            builder: (_, _) => const Scaffold(body: Text('SIGN_IN_FIRST_LAUNCH')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(authRepo),
            currentUserProvider.overrideWithValue(authRepo.user),
            securityRepositoryProvider.overrideWithValue(_FakeSecurityRepo()),
            deleteAccountUseCaseProvider.overrideWithValue(useCase),
            currentMonthRemainingProvider.overrideWith(
              (ref) async => const MonthRemaining(
                budget: 100000,
                expenses: 0,
                income: 0,
                goalSavings: 0,
                monthMoney: 100000,
                remaining: 100000,
                yearMonth: '2026-12',
              ),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final deleteItem = find.text('حذف الحساب وكل بياناتي');
      await tester.ensureVisible(deleteItem);
      await tester.pumpAndSettle();
      expect(deleteItem, findsOneWidget);

      await tester.tap(deleteItem);
      await tester.pumpAndSettle();

      expect(find.byType(DeleteAccountDialog), findsOneWidget);

      // Confirm button must start disabled
      final confirmBtnFinder = find.widgetWithText(ElevatedButton, 'حذف الحساب نهائياً');
      expect(confirmBtnFinder, findsOneWidget);
      expect(tester.widget<ElevatedButton>(confirmBtnFinder).onPressed, isNull);

      // Wrong word keeps it disabled
      await tester.enterText(find.byType(TextField), 'مسح');
      await tester.pump();
      expect(tester.widget<ElevatedButton>(confirmBtnFinder).onPressed, isNull);

      // Typing "حذف" enables it
      await tester.enterText(find.byType(TextField), 'حذف');
      await tester.pump();
      expect(tester.widget<ElevatedButton>(confirmBtnFinder).onPressed, isNotNull);

      await tester.tap(confirmBtnFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(stopped, isTrue);
      expect(wiped, isTrue);
      expect(authRepo.signOutCalls, equals(1));
      expect(find.text('تم حذف حسابك وكل بياناتك بنجاح'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(find.text('SIGN_IN_FIRST_LAUNCH'), findsOneWidget);
    });
  });

  group('Zero Sensitive Logging Audit', () {
    test('delete account implementation files contain no print or debugPrint calls', () async {
      const filesToCheck = [
        'lib/features/auth/domain/usecases/delete_account_usecase.dart',
        'lib/features/auth/data/services/local_data_wiper.dart',
        'lib/features/settings/presentation/widgets/delete_account_dialog.dart',
      ];
      for (final path in filesToCheck) {
        final content = await File(path).readAsString();
        expect(content.contains('debugPrint('), isFalse, reason: '$path should not log');
        expect(RegExp(r'\bprint\(').hasMatch(content), isFalse, reason: '$path should not print');
      }
    });
  });
}
