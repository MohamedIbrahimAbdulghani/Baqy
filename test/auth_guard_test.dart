import 'dart:async';
import 'dart:typed_data';
import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/routing/app_router.dart';
import 'package:baqy/core/theme/app_theme.dart';
import 'package:baqy/features/auth/domain/models/account_status.dart';
import 'package:baqy/features/auth/domain/models/auth_delete_status.dart';
import 'package:baqy/features/auth/domain/models/auth_user.dart';
import 'package:baqy/features/auth/domain/models/google_reauth_status.dart';
import 'package:baqy/features/auth/domain/repositories/auth_repository.dart';
import 'package:baqy/features/auth/presentation/providers/auth_providers.dart';
import 'package:baqy/features/backup/data/datasources/backup_remote_data_source.dart';
import 'package:baqy/features/backup/domain/models/backup_meta.dart';
import 'package:baqy/features/backup/presentation/providers/backup_providers.dart';
import 'package:baqy/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:baqy/features/expenses/presentation/providers/expense_providers.dart';
import 'package:baqy/features/goals/domain/models/goal_item.dart';
import 'package:baqy/features/goals/presentation/providers/goal_providers.dart';
import 'package:baqy/features/shell/presentation/screens/main_shell_screen.dart';
import 'package:baqy/l10n/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.userToReturn});

  AuthUser? userToReturn;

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
    userToReturn = null;
  }
}

class _FakeBackupRemoteDataSource implements BackupRemoteDataSource {
  @override
  Future<bool> cleanupLegacyMeta(String uid) async => true;

  @override
  Future<void> deleteBackupStrict(String uid) => deleteBackup(uid);

  @override
  Future<void> deleteBackup(String uid) async {}

  @override
  Future<List<Uint8List>> getChunks(String uid, int chunkCount) async => [];

  @override
  Future<BackupMeta?> getMeta(String uid) async => null;

  @override
  Future<void> uploadBackup({
    required String uid,
    required BackupMeta meta,
    required List<Uint8List> chunks,
  }) async {}

  @override
  Stream<BackupMeta?> watchMeta(String uid) => Stream.value(null);
}

class _FakeSelectedYearMonthNotifier extends SelectedYearMonthNotifier {
  _FakeSelectedYearMonthNotifier(this._initial);
  final String _initial;

  @override
  String build() => _initial;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ExpenseRepositoryImpl repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    authCheckOverride = null;
    isAccountSuspended = false;
    isCheckingAccountSecurity = false;
    isSigningOut = false;
    isSigningIn = false;
    MainShellScreen.enableSecurityTimer = false;
    db = AppDatabase(NativeDatabase.memory());
    repository = ExpenseRepositoryImpl(db);
  });

  tearDown(() async {
    authCheckOverride = null;
    isAccountSuspended = false;
    isCheckingAccountSecurity = false;
    isSigningOut = false;
    isSigningIn = false;
    MainShellScreen.enableSecurityTimer = true;
    appRouter.go('/');
    await db.close();
  });

  Future<void> pumpRouterApp(
    WidgetTester tester, {
    required AuthUser? fakeUser,
    bool firebaseInitFailed = true,
    Future<void> Function()? firebaseInitializer,
  }) async {
    final fakeAuth = _FakeAuthRepository(userToReturn: fakeUser);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuth),
          backupRemoteDataSourceProvider
              .overrideWithValue(_FakeBackupRemoteDataSource()),
          appDatabaseProvider.overrideWithValue(db),
          expenseRepositoryProvider.overrideWithValue(repository),
          goalsStreamProvider
              .overrideWith((ref) => Stream.value(<GoalItem>[])),
          selectedYearMonthProvider.overrideWith(
            () => _FakeSelectedYearMonthNotifier('2026-11'),
          ),
          firebaseInitFailedProvider.overrideWith(
            () => FirebaseInitFailedNotifier(initialFailed: firebaseInitFailed),
          ),
          if (firebaseInitializer != null)
            firebaseInitializerProvider.overrideWithValue(firebaseInitializer),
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
  }

  group('Strict Auth Guard & Router Security Tests', () {
    testWidgets(
      'Unauthenticated user attempting to access /main is strictly redirected to /sign-in',
      (tester) async {
        authCheckOverride = () => false;
        expect(isUserAuthenticated(), isFalse);

        await pumpRouterApp(tester, fakeUser: null);
        appRouter.go('/main');
        await tester.pumpAndSettle();

        expect(
          appRouter.routeInformationProvider.value.uri.path,
          equals('/sign-in'),
        );
        expect(find.text('أهلاً بيك في Baqy'), findsOneWidget);
      },
    );

    testWidgets(
      'Unauthenticated user attempting to access /settings is redirected to /sign-in',
      (tester) async {
        authCheckOverride = () => false;

        await pumpRouterApp(tester, fakeUser: null);
        appRouter.go('/settings');
        await tester.pumpAndSettle();

        expect(
          appRouter.routeInformationProvider.value.uri.path,
          equals('/sign-in'),
        );
        expect(find.text('أهلاً بيك في Baqy'), findsOneWidget);
      },
    );

    testWidgets(
      'Unauthenticated user attempting to access /add-expense is redirected to /sign-in',
      (tester) async {
        authCheckOverride = () => false;

        await pumpRouterApp(tester, fakeUser: null);
        appRouter.go('/add-expense');
        await tester.pumpAndSettle();

        expect(
          appRouter.routeInformationProvider.value.uri.path,
          equals('/sign-in'),
        );
        expect(find.text('أهلاً بيك في Baqy'), findsOneWidget);
      },
    );

    testWidgets(
      'Unauthenticated user can access /sign-in without redirection',
      (tester) async {
        authCheckOverride = () => false;

        await pumpRouterApp(tester, fakeUser: null);
        appRouter.go('/sign-in');
        await tester.pumpAndSettle();

        expect(
          appRouter.routeInformationProvider.value.uri.path,
          equals('/sign-in'),
        );
        expect(find.text('أهلاً بيك في Baqy'), findsOneWidget);
      },
    );

    testWidgets(
      'Authenticated user attempting to visit /sign-in is redirected to /main',
      (tester) async {
        authCheckOverride = () => true;
        expect(isUserAuthenticated(), isTrue);

        const signedInUser = AuthUser(
          uid: 'test-uid',
          displayName: 'Test User',
          email: 'test@example.com',
        );

        await pumpRouterApp(tester, fakeUser: signedInUser);
        appRouter.go('/sign-in');
        await tester.pumpAndSettle();

        expect(
          appRouter.routeInformationProvider.value.uri.path,
          equals('/main'),
        );
        expect(find.byType(MainShellScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Signing out immediately triggers auth guard redirect to /sign-in',
      (tester) async {
        authCheckOverride = () => true;

        const signedInUser = AuthUser(
          uid: 'test-uid',
          displayName: 'Test User',
          email: 'test@example.com',
        );

        await pumpRouterApp(tester, fakeUser: signedInUser);
        appRouter.go('/main');
        await tester.pumpAndSettle();
        expect(
          appRouter.routeInformationProvider.value.uri.path,
          equals('/main'),
        );

        // User signs out
        authCheckOverride = () => false;
        appAuthNotifier.notifyAuthChanged();
        await tester.pumpAndSettle();

        expect(
          appRouter.routeInformationProvider.value.uri.path,
          equals('/sign-in'),
        );
        expect(find.text('أهلاً بيك في Baqy'), findsOneWidget);
      },
    );

    testWidgets(
      'Fail closed: when Firebase is NOT initialized, isUserAuthenticated is false and protected routes never open',
      (tester) async {
        // No authCheckOverride and no initialized Firebase apps
        authCheckOverride = null;
        expect(Firebase.apps, isEmpty);
        expect(isUserAuthenticated(), isFalse);

        await pumpRouterApp(tester, fakeUser: null);

        for (final route in ['/main', '/settings', '/add-expense']) {
          appRouter.go(route);
          await tester.pumpAndSettle();

          expect(
            appRouter.routeInformationProvider.value.uri.path,
            equals('/sign-in'),
            reason: 'Protected route $route must redirect to /sign-in when Firebase is not initialized',
          );
        }
      },
    );

    testWidgets(
      'Splash with failed Firebase init shows retry screen and tapping retry calls init again',
      (tester) async {
        authCheckOverride = () => false;
        int initAttempts = 0;

        await pumpRouterApp(
          tester,
          fakeUser: null,
          firebaseInitFailed: true,
          firebaseInitializer: () async {
            initAttempts++;
            if (initAttempts == 1) {
              throw Exception('Network unavailable');
            }
          },
        );

        appRouter.go('/');
        await tester.pumpAndSettle();

        expect(
          find.text('في مشكلة في الاتصال بالخدمة، حاول تاني'),
          findsOneWidget,
        );
        expect(find.text('حاول تاني'), findsOneWidget);
        expect(initAttempts, equals(0));
        expect(
          appRouter.routeInformationProvider.value.uri.path,
          equals('/'),
        );

        // First retry fails: init is called, no endless spinner, stays on retry screen
        await tester.tap(find.text('حاول تاني'));
        await tester.pumpAndSettle();

        expect(initAttempts, equals(1));
        expect(
          find.text('في مشكلة في الاتصال بالخدمة، حاول تاني'),
          findsOneWidget,
        );
        expect(find.text('حاول تاني'), findsOneWidget);
        expect(
          appRouter.routeInformationProvider.value.uri.path,
          equals('/'),
        );

        // Second retry succeeds with signed-out user: navigates to /sign-in, never /main
        await tester.tap(find.text('حاول تاني'));
        await tester.pumpAndSettle();

        expect(initAttempts, equals(2));
        expect(
          appRouter.routeInformationProvider.value.uri.path,
          equals('/sign-in'),
        );
      },
    );
  });
}
