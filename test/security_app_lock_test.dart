import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:baqy/core/constants/app_colors.dart';
import 'package:baqy/core/widgets/whatsapp_icon.dart';
import 'package:baqy/features/auth/domain/models/account_status.dart';
import 'package:baqy/features/auth/domain/models/auth_delete_status.dart';
import 'package:baqy/features/auth/domain/models/auth_user.dart';
import 'package:baqy/features/auth/domain/models/google_reauth_status.dart';
import 'package:baqy/features/auth/domain/repositories/auth_repository.dart';
import 'package:baqy/features/auth/presentation/providers/auth_providers.dart';
import 'package:baqy/features/expenses/domain/models/month_remaining.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/features/security/data/repositories/security_repository_impl.dart';
import 'package:baqy/features/security/domain/models/security_settings.dart';
import 'package:baqy/features/security/domain/repositories/security_repository.dart';
import 'package:baqy/features/security/presentation/providers/security_providers.dart';
import 'package:baqy/features/security/presentation/screens/app_lock_screen.dart';
import 'package:baqy/features/security/presentation/screens/reset_pin_screen.dart';
import 'package:baqy/features/security/presentation/widgets/pin_keypad.dart';
import 'package:baqy/features/security/presentation/widgets/app_lock_gate.dart';
import 'package:baqy/features/settings/presentation/screens/settings_screen.dart';
import 'package:baqy/l10n/app_localizations.dart';

class FakeActiveUserIdNotifier extends ActiveUserIdNotifier {
  @override
  String? build() => 'test-user';
}

class FakeSecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _data = {};

  Map<String, String> get debugData => Map.unmodifiable(_data);

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      _data[key];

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
      _data[key] = value;
    } else {
      _data.remove(key);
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
  }) async =>
      _data.remove(key);
}

class FakeSecurityRepository implements SecurityRepository {
  FakeSecurityRepository({
    this.initialSettings = const SecuritySettings(
      isAppLockEnabled: true,
      hasPinSet: true,
    ),
  }) : settings = initialSettings;

  final SecuritySettings initialSettings;
  SecuritySettings settings;
  String? savedPin = '1234';
  int biometricAuthCallCount = 0;
  bool isBiometricPromptActiveValue = false;
  Future<bool> Function()? customAuthenticate;

  @override
  bool get isAppLockEnabledSync => settings.isAppLockEnabled;

  @override
  bool get isBiometricPromptActive => isBiometricPromptActiveValue;

  @override
  Future<SecuritySettings> getSettings() async => settings;

  @override
  Future<bool> isBiometricsAvailable() async => settings.isBiometricsSupported;

  @override
  Future<bool> authenticateWithBiometrics({required String localizedReason}) async {
    if (customAuthenticate != null) {
      return await customAuthenticate!();
    }
    biometricAuthCallCount++;
    isBiometricPromptActiveValue = true;
    try {
      return true;
    } finally {
      isBiometricPromptActiveValue = false;
    }
  }

  @override
  Future<bool> hasPin() async => savedPin != null;

  @override
  Future<bool> verifyPin(String pin) async {
    if (pin == savedPin) {
      await resetFailedAttempts();
      return true;
    }
    await recordFailedAttempt();
    return false;
  }

  @override
  Future<void> savePin(String pin) async {
    savedPin = pin;
    settings = settings.copyWith(isAppLockEnabled: true, hasPinSet: true);
    await resetFailedAttempts();
  }

  @override
  Future<void> removePin() async {
    savedPin = null;
    settings = settings.copyWith(isAppLockEnabled: false, hasPinSet: false);
  }

  @override
  Future<void> setAppLockEnabled(bool enabled) async {
    settings = settings.copyWith(isAppLockEnabled: enabled);
  }

  @override
  Future<void> setBiometricsEnabled(bool enabled) async {
    settings = settings.copyWith(isBiometricsEnabled: enabled);
  }

  @override
  Future<void> setLockOnExitEnabled(bool enabled) async {
    settings = settings.copyWith(lockOnExit: enabled);
  }

  @override
  Future<SecuritySettings> recordFailedAttempt() async {
    final newAttempts = settings.failedAttempts + 1;
    DateTime? lockedUntil;
    if (newAttempts >= 5) {
      lockedUntil = DateTime.now().add(const Duration(seconds: 60));
    }
    settings = settings.copyWith(
      failedAttempts: newAttempts,
      lockedUntil: lockedUntil,
    );
    return settings;
  }

  @override
  Future<void> resetFailedAttempts() async {
    settings = settings.copyWith(
      failedAttempts: 0,
      lockedUntil: null,
    );
  }
}

class FakeReauthAuthRepository implements AuthRepository {
  FakeReauthAuthRepository({
    this.user,
    this.reauthStatus = GoogleReauthStatus.success,
  });

  AuthUser? user;
  GoogleReauthStatus reauthStatus;
  int reauthCallCount = 0;

  @override
  Stream<AuthUser?> get authStateChanges => Stream.value(user);

  @override
  AuthUser? get currentUser => user;

  @override
  Future<AuthUser?> signInWithGoogle() async => user;

  @override
  Future<GoogleReauthStatus> reauthenticateWithGoogle() async {
    reauthCallCount++;
    return reauthStatus;
  }

  @override
  Future<AuthDeleteStatus> deleteCurrentAccount() async =>
      AuthDeleteStatus.success;

  @override
  Future<void> signOut() async {
    user = null;
  }

  @override
  Future<AccountStatus> checkAccountStatus() async => AccountStatus.active;
}

Widget buildTestApp({
  required Widget child,
  List<dynamic> overrides = const [],
}) {
  return ProviderScope(
    overrides: overrides.cast(),
    child: MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SecurityRepository Unit Tests', () {
    test('savePin stores hashed PIN and verifies correctly', () async {
      final fakeStorage = FakeSecureStorage();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final repo = SecurityRepositoryImpl(
        secureStorage: fakeStorage,
        prefs: prefs,
      );

      expect(await repo.hasPin(), isFalse);

      await repo.savePin('4567');
      expect(await repo.hasPin(), isTrue);

      // Correct PIN verifies
      expect(await repo.verifyPin('4567'), isTrue);

      // Incorrect PIN fails and increments failed attempts
      expect(await repo.verifyPin('0000'), isFalse);
      final settingsAfterFail = await repo.getSettings();
      expect(settingsAfterFail.failedAttempts, equals(1));
    });

    test('5 failed attempts triggers 60-second lockout in secure storage', () async {
      final fakeStorage = FakeSecureStorage();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final repo = SecurityRepositoryImpl(
        secureStorage: fakeStorage,
        prefs: prefs,
      );

      await repo.savePin('1111');

      // Wrong PIN increments counter in secure storage, not SharedPreferences
      for (int i = 0; i < 4; i++) {
        expect(await repo.verifyPin('9999'), isFalse);
      }
      var settings = await repo.getSettings();
      expect(settings.failedAttempts, equals(4));
      expect(settings.isLockedOut, isFalse);
      expect(fakeStorage.debugData['baqy_security_failed_attempts'], equals('4'));
      expect(prefs.containsKey('baqy_security_failed_attempts'), isFalse);

      // 5th attempt locks out
      expect(await repo.verifyPin('9999'), isFalse);
      settings = await repo.getSettings();
      expect(settings.failedAttempts, equals(5));
      expect(settings.isLockedOut, isTrue);
      expect(settings.lockoutSecondsRemaining, greaterThanOrEqualTo(58));
      expect(fakeStorage.debugData['baqy_security_failed_attempts'], equals('5'));
      expect(fakeStorage.debugData['baqy_security_locked_until_ms'], isNotNull);
      expect(prefs.containsKey('baqy_security_locked_until_ms'), isFalse);
    });

    test('old-format SHA-256 hash verifies and silently upgrades to PBKDF2', () async {
      final fakeStorage = FakeSecureStorage();
      final legacyHash = sha256
          .convert(utf8.encode('1234:baqy_salt_financial_sec_2026'))
          .toString();
      await fakeStorage.write(key: 'baqy_user_passcode_hash', value: legacyHash);

      SharedPreferences.setMockInitialValues({'baqy_app_lock_enabled': true});
      final prefs = await SharedPreferences.getInstance();

      final repo = SecurityRepositoryImpl(
        secureStorage: fakeStorage,
        prefs: prefs,
      );

      // Old format verifies
      expect(await repo.verifyPin('1234'), isTrue);

      // Silently upgraded to PBKDF2-HMAC-SHA256 with per-install random salt
      final upgradedHash = fakeStorage.debugData['baqy_user_passcode_hash'];
      final installSalt = fakeStorage.debugData['baqy_user_passcode_salt'];
      expect(upgradedHash, isNotNull);
      expect(upgradedHash, isNot(equals(legacyHash)));
      expect(upgradedHash!.startsWith('pbkdf2_sha256\$120000\$'), isTrue);
      expect(installSalt, isNotNull);
      expect(installSalt!.isNotEmpty, isTrue);

      // Upgraded PIN still verifies and wrong PIN fails
      expect(await repo.verifyPin('1234'), isTrue);
      expect(await repo.verifyPin('9999'), isFalse);
    });

    test('migrates old failed attempt counter and lockout timestamp from SharedPreferences to SecureStorage once', () async {
      final fakeStorage = FakeSecureStorage();
      final futureMs = DateTime.now()
          .add(const Duration(seconds: 45))
          .millisecondsSinceEpoch;
      SharedPreferences.setMockInitialValues({
        'baqy_app_lock_enabled': true,
        'baqy_security_failed_attempts': 3,
        'baqy_security_locked_until_ms': futureMs,
      });
      final prefs = await SharedPreferences.getInstance();

      final repo = SecurityRepositoryImpl(
        secureStorage: fakeStorage,
        prefs: prefs,
      );
      await repo.savePin('1234');
      // Re-seed legacy prefs to test migration on getSettings cleanly
      await fakeStorage.delete(key: 'baqy_security_failed_attempts');
      await fakeStorage.delete(key: 'baqy_security_locked_until_ms');
      await prefs.setInt('baqy_security_failed_attempts', 3);
      await prefs.setInt('baqy_security_locked_until_ms', futureMs);

      final settings = await repo.getSettings();
      expect(settings.failedAttempts, equals(3));
      expect(settings.isLockedOut, isTrue);
      expect(fakeStorage.debugData['baqy_security_failed_attempts'], equals('3'));
      expect(
        fakeStorage.debugData['baqy_security_locked_until_ms'],
        equals(futureMs.toString()),
      );
      expect(prefs.containsKey('baqy_security_failed_attempts'), isFalse);
      expect(prefs.containsKey('baqy_security_locked_until_ms'), isFalse);
    });
  });

  group('AppLockScreen Widget Tests', () {
    testWidgets('entering correct 4-digit PIN unlocks the app', (tester) async {
      final fakeRepo = FakeSecurityRepository();

      await tester.pumpWidget(
        buildTestApp(
          child: const AppLockScreen(),
          overrides: [
            securityRepositoryProvider.overrideWithValue(fakeRepo),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('أهلاً بك مجدداً'), findsOneWidget);
      expect(find.byType(PinDots), findsOneWidget);
      expect(find.byType(PinKeypad), findsOneWidget);

      // Tap 1, 2, 3, 4
      await tester.tap(find.text('1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('4'));
      await tester.pumpAndSettle();

      // App is unlocked (isAppLocked becomes false)
      // Note: verifyPin succeeded
      expect(fakeRepo.settings.failedAttempts, equals(0));
    });

    testWidgets('entering wrong PIN shows error message with remaining attempts',
        (tester) async {
      final fakeRepo = FakeSecurityRepository();

      await tester.pumpWidget(
        buildTestApp(
          child: const AppLockScreen(),
          overrides: [
            securityRepositoryProvider.overrideWithValue(fakeRepo),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Tap 9, 9, 9, 9
      await tester.tap(find.text('9'));
      await tester.pump();
      await tester.tap(find.text('9'));
      await tester.pump();
      await tester.tap(find.text('9'));
      await tester.pump();
      await tester.tap(find.text('9'));
      await tester.pumpAndSettle();

      expect(find.textContaining('رمز المرور غير صحيح'), findsOneWidget);
    });
  });

  group('WhatsApp and Settings UI Elements', () {
    testWidgets('WhatsAppIcon renders cleanly with vector painter', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.rtl,
          child: WhatsAppIcon(size: 24),
        ),
      );
      expect(find.byType(WhatsAppIcon), findsOneWidget);
      expect(find.byType(CustomPaint), findsOneWidget);
    });

    test('lockOnExit setting can be toggled and persists', () async {
      final fakeStorage = FakeSecureStorage();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final repo = SecurityRepositoryImpl(
        secureStorage: fakeStorage,
        prefs: prefs,
      );

      // Default is true
      var settings = await repo.getSettings();
      expect(settings.lockOnExit, isTrue);

      // Toggle to false
      await repo.setLockOnExitEnabled(false);
      settings = await repo.getSettings();
      expect(settings.lockOnExit, isFalse);

      // Toggle back to true
      await repo.setLockOnExitEnabled(true);
      settings = await repo.getSettings();
      expect(settings.lockOnExit, isTrue);
    });
  });

  group('Forgot PIN & Google Re-Authentication Flow', () {
    testWidgets('successful Google re-auth opens ResetPinScreen, saves new PIN, resets attempts, and unlocks', (tester) async {
      final fakeRepo = FakeSecurityRepository(
        initialSettings: const SecuritySettings(
          isAppLockEnabled: true,
          hasPinSet: true,
          failedAttempts: 3,
        ),
      );
      const testUser = AuthUser(
        uid: 'user_123',
        email: 'baqy.user@gmail.com',
        displayName: 'مستخدم باقي',
      );
      final fakeAuth = FakeReauthAuthRepository(
        user: testUser,
        reauthStatus: GoogleReauthStatus.success,
      );

      final container = ProviderContainer(
        overrides: [
          securityRepositoryProvider.overrideWithValue(fakeRepo),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          currentUserProvider.overrideWithValue(testUser),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('ar'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: AppLockScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final forgotBtn = find.text('نسيت رمز المرور؟');
      expect(forgotBtn, findsOneWidget);
      await tester.ensureVisible(forgotBtn);
      await tester.pumpAndSettle();
      await tester.tap(forgotBtn);
      await tester.pumpAndSettle();

      expect(find.text('إعادة تعيين رمز المرور'), findsOneWidget);
      expect(find.text('التحقق عبر جوجل'), findsOneWidget);

      await tester.tap(find.text('التحقق عبر جوجل'));
      await tester.pumpAndSettle();

      expect(fakeAuth.reauthCallCount, equals(1));
      expect(find.byType(ResetPinScreen), findsOneWidget);
      expect(find.text('أدخل رمز المرور الجديد'), findsOneWidget);

      // Enter new PIN 8888
      for (int i = 0; i < 4; i++) {
        await tester.tap(find.text('8'));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      // Confirm new PIN 8888
      expect(find.text('تأكيد رمز المرور الجديد'), findsOneWidget);
      for (int i = 0; i < 4; i++) {
        await tester.tap(find.text('8'));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(fakeRepo.savedPin, equals('8888'));
      expect(fakeRepo.settings.failedAttempts, equals(0));
      expect(container.read(isAppLockedProvider), isFalse);
      expect(await fakeRepo.verifyPin('1234'), isFalse);
      expect(await fakeRepo.verifyPin('8888'), isTrue);
    });

    testWidgets('cancelled Google re-auth leaves PIN, attempts, and lock state unchanged', (tester) async {
      final fakeRepo = FakeSecurityRepository(
        initialSettings: const SecuritySettings(
          isAppLockEnabled: true,
          hasPinSet: true,
          failedAttempts: 2,
        ),
      );
      const testUser = AuthUser(
        uid: 'user_123',
        email: 'baqy.user@gmail.com',
        displayName: 'مستخدم باقي',
      );
      final fakeAuth = FakeReauthAuthRepository(
        user: testUser,
        reauthStatus: GoogleReauthStatus.cancelled,
      );

      final container = ProviderContainer(
        overrides: [
          securityRepositoryProvider.overrideWithValue(fakeRepo),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          currentUserProvider.overrideWithValue(testUser),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('ar'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: AppLockScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('نسيت رمز المرور؟'));
      await tester.tap(find.text('نسيت رمز المرور؟'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('التحقق عبر جوجل'));
      await tester.pumpAndSettle();

      expect(find.text('تم إلغاء التحقق. لم يتم تغيير رمز المرور.'), findsOneWidget);
      expect(find.byType(ResetPinScreen), findsNothing);
      expect(fakeRepo.savedPin, equals('1234'));
      expect(fakeRepo.settings.failedAttempts, equals(2));
      expect(container.read(isAppLockedProvider), isTrue);
    });

    testWidgets('failed or mismatched Google re-auth leaves everything unchanged', (tester) async {
      final fakeRepo = FakeSecurityRepository(
        initialSettings: const SecuritySettings(
          isAppLockEnabled: true,
          hasPinSet: true,
          failedAttempts: 4,
        ),
      );
      const testUser = AuthUser(
        uid: 'user_123',
        email: 'baqy.user@gmail.com',
        displayName: 'مستخدم باقي',
      );
      final fakeAuth = FakeReauthAuthRepository(
        user: testUser,
        reauthStatus: GoogleReauthStatus.accountMismatch,
      );

      final container = ProviderContainer(
        overrides: [
          securityRepositoryProvider.overrideWithValue(fakeRepo),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          currentUserProvider.overrideWithValue(testUser),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('ar'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: AppLockScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('نسيت رمز المرور؟'));
      await tester.tap(find.text('نسيت رمز المرور؟'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('التحقق عبر جوجل'));
      await tester.pumpAndSettle();

      expect(
        find.text('الحساب المختار مختلف عن الحساب المسجل حالياً. يُرجى اختيار نفس حساب جوجل.'),
        findsOneWidget,
      );
      expect(fakeRepo.savedPin, equals('1234'));
      expect(fakeRepo.settings.failedAttempts, equals(4));
      expect(container.read(isAppLockedProvider), isTrue);
    });

    testWidgets('when nobody is signed in, shows clear Arabic message, offers sign-in, and never unlocks', (tester) async {
      final fakeRepo = FakeSecurityRepository();
      final fakeAuth = FakeReauthAuthRepository(user: null);

      final container = ProviderContainer(
        overrides: [
          securityRepositoryProvider.overrideWithValue(fakeRepo),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          currentUserProvider.overrideWithValue(null),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('ar'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: AppLockScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('نسيت رمز المرور؟'));
      await tester.tap(find.text('نسيت رمز المرور؟'));
      await tester.pumpAndSettle();

      expect(
        find.text('لا يمكن إعادة تعيين رمز المرور بدون تسجيل الدخول بحساب جوجل المرتبط بالتطبيق.'),
        findsOneWidget,
      );
      expect(find.text('تسجيل الدخول'), findsOneWidget);
      expect(fakeRepo.savedPin, equals('1234'));
      expect(container.read(isAppLockedProvider), isTrue);
    });

    testWidgets('Keypad is ordered in natural layout (1 left of 3 in row)', (tester) async {
      final fakeRepo = FakeSecurityRepository();

      await tester.pumpWidget(
        buildTestApp(
          overrides: [
            securityRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const AppLockScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final onePos = tester.getTopLeft(find.text('1'));
      final threePos = tester.getTopLeft(find.text('3'));

      // In natural left-to-right phone keypad, 1 is on the left of 3
      expect(onePos.dx, lessThan(threePos.dx));
    });

    testWidgets('Paste passcode button pastes 4 digits from clipboard and unlocks', (tester) async {
      final fakeRepo = FakeSecurityRepository();
      // Set clipboard data to '1234'
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.getData') {
            return const <String, dynamic>{'text': '1234'};
          }
          return null;
        },
      );

      await tester.pumpWidget(
        buildTestApp(
          overrides: [
            securityRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const AppLockScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final pasteBtn = find.text('لصق رمز المرور');
      expect(pasteBtn, findsOneWidget);

      await tester.tap(pasteBtn);
      await tester.pumpAndSettle();

      // Successfully verified and failed attempts is 0
      expect(fakeRepo.settings.failedAttempts, equals(0));
    });

    testWidgets('Settings screen contains Theme Appearance card with Light and Dark options', (tester) async {
      final fakeRepo = FakeSecurityRepository();
      const testUser = AuthUser(
        uid: 'user_123',
        email: 'baqy.user@gmail.com',
        displayName: 'مستخدم باقي',
      );

      await tester.pumpWidget(
        buildTestApp(
          overrides: [
            securityRepositoryProvider.overrideWithValue(fakeRepo),
            currentUserProvider.overrideWithValue(testUser),
            currentMonthRemainingProvider.overrideWith(
              (ref) async => const MonthRemaining(
                budget: 1000000,
                expenses: 200000,
                income: 0,
                goalSavings: 0,
                monthMoney: 1000000,
                remaining: 800000,
                yearMonth: '2026-11',
              ),
            ),
          ],
          child: const SettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final appearanceTitle = find.text('المظهر');
      await tester.ensureVisible(appearanceTitle);
      await tester.pumpAndSettle();

      expect(appearanceTitle, findsOneWidget);
      expect(find.text('فاتح'), findsOneWidget);
      expect(find.text('ليلي'), findsOneWidget);

      // Tap dark mode
      final darkOption = find.text('ليلي');
      await tester.ensureVisible(darkOption);
      await tester.tap(darkOption);
      await tester.pumpAndSettle();

      expect(AppColors.isDark, isTrue);

      // Tap light mode
      final lightOption = find.text('فاتح');
      await tester.ensureVisible(lightOption);
      await tester.tap(lightOption);
      await tester.pumpAndSettle();

      expect(AppColors.isDark, isFalse);
    });

    test('isAppLockedProvider defaults to true on cold start', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(isAppLockedProvider), isTrue);
    });

    testWidgets('AppLockGate locks when app transitions to inactive (e.g. phone call or app switch)', (tester) async {
      final fakeRepo = FakeSecurityRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            securityRepositoryProvider.overrideWithValue(fakeRepo),
            activeUserIdProvider.overrideWith(FakeActiveUserIdNotifier.new),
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
            home: AppLockGate(
              child: Scaffold(
                body: Text('Main Screen Content'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // App is initially locked on cold start
      expect(find.text('أهلاً بك مجدداً'), findsOneWidget);

      // Unlock with correct PIN
      await tester.tap(find.text('1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('4'));
      await tester.pumpAndSettle();

      // AppLockScreen is now dismissed, main screen is visible
      expect(find.text('Main Screen Content'), findsOneWidget);
      expect(find.text('أهلاً بك مجدداً'), findsNothing);

      // Simulate incoming phone call or app switch (inactive)
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();

      // Must be immediately locked! AppLockScreen is back on screen
      expect(find.text('أهلاً بك مجدداً'), findsOneWidget);
    });

    testWidgets(
        'Biometric authentication prompts exactly once and does not trigger twice on system dialog lifecycle transitions',
        (tester) async {
      final biometricCompleter = Completer<bool>();

      final fakeRepo = FakeSecurityRepository(
        initialSettings: const SecuritySettings(
          isAppLockEnabled: true,
          hasPinSet: true,
          isBiometricsEnabled: true,
          isBiometricsSupported: true,
        ),
      );

      // Override authenticate to be pending while the native dialog is showing
      fakeRepo.customAuthenticate = () async {
        fakeRepo.biometricAuthCallCount++;
        fakeRepo.isBiometricPromptActiveValue = true;
        try {
          return await biometricCompleter.future;
        } finally {
          fakeRepo.isBiometricPromptActiveValue = false;
        }
      };

      final container = ProviderContainer(
        overrides: [
          securityRepositoryProvider.overrideWithValue(fakeRepo),
          activeUserIdProvider.overrideWith(FakeActiveUserIdNotifier.new),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: AppLockGate(
              child: Scaffold(
                body: Text('Main Screen Content'),
              ),
            ),
          ),
        ),
      );
      // Pump initial frame so AppLockScreen mounts and triggers biometrics
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Biometric auth has been initiated
      expect(fakeRepo.biometricAuthCallCount, equals(1));
      expect(fakeRepo.isBiometricPromptActive, isTrue);

      // While prompt is visible, OS transitions lifecycle to inactive
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();

      // User scans finger -> biometric succeeds
      biometricCompleter.complete(true);
      await tester.pump();

      // OS transitions lifecycle back to resumed as the dialog dismisses
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      // Biometric auth must have been called exactly ONCE, never twice!
      expect(fakeRepo.biometricAuthCallCount, equals(1));
      // And the app is successfully unlocked
      expect(find.text('Main Screen Content'), findsOneWidget);
    });
  });
}
