import 'dart:typed_data';
import 'package:baqy/core/database/app_database.dart';
import 'package:baqy/core/database/connection/account_database_manager.dart';
import 'package:baqy/core/routing/app_router.dart';
import 'package:baqy/features/auth/domain/models/account_status.dart';
import 'package:baqy/features/auth/domain/models/auth_delete_status.dart';
import 'package:baqy/features/auth/domain/models/auth_user.dart';
import 'package:baqy/features/auth/domain/models/google_reauth_status.dart';
import 'package:baqy/features/auth/domain/repositories/auth_repository.dart';
import 'package:baqy/features/auth/presentation/providers/auth_providers.dart';
import 'package:baqy/features/backup/data/datasources/backup_remote_data_source.dart';
import 'package:baqy/features/backup/domain/models/backup_meta.dart';
import 'package:baqy/features/backup/presentation/providers/backup_providers.dart';
import 'package:baqy/features/shell/presentation/screens/main_shell_screen.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const AuthUser defaultTestAuthUser = AuthUser(
  uid: 'test-uid',
  displayName: 'Test User',
  email: 'test@example.com',
);

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.userToReturn = defaultTestAuthUser});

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

class FakeBackupRemoteDataSource implements BackupRemoteDataSource {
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

class FakeAccountDatabaseManager extends Fake implements AccountDatabaseManager {
  FakeAccountDatabaseManager(this.db);

  final AppDatabase db;

  @override
  Future<AppDatabase> openDatabaseForAccount(String accountId) async => db;
}

class FakeActiveUserIdNotifier extends ActiveUserIdNotifier {
  FakeActiveUserIdNotifier(this._uid);

  final String? _uid;

  @override
  String? build() => _uid;
}

List<Override> firebaseTestOverrides({
  AppDatabase? db,
  AuthUser? user = defaultTestAuthUser,
}) {
  return [
    authRepositoryProvider.overrideWithValue(
      FakeAuthRepository(userToReturn: user),
    ),
    backupRemoteDataSourceProvider.overrideWithValue(
      FakeBackupRemoteDataSource(),
    ),
    backupSyncControllerProvider.overrideWithValue(null),
    firebaseInitFailedProvider.overrideWith(
      () => FirebaseInitFailedNotifier(initialFailed: false),
    ),
    if (db != null)
      accountDatabaseManagerProvider.overrideWithValue(
        FakeAccountDatabaseManager(db),
      ),
    activeUserIdProvider.overrideWith(
      () => FakeActiveUserIdNotifier(user?.uid),
    ),
  ];
}

void setUpFirebaseTestEnvironment() {
  SharedPreferences.setMockInitialValues({});
  authCheckOverride = () => true;
  isAccountSuspended = false;
  isCheckingAccountSecurity = false;
  isSigningOut = false;
  isSigningIn = false;
  MainShellScreen.enableSecurityTimer = false;
}

void tearDownFirebaseTestEnvironment() {
  authCheckOverride = null;
  isAccountSuspended = false;
  isCheckingAccountSecurity = false;
  isSigningOut = false;
  isSigningIn = false;
  MainShellScreen.enableSecurityTimer = true;
  appRouter.go('/');
}
