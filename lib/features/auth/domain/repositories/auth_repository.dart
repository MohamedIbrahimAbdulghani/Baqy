import '../models/account_status.dart';
import '../models/auth_delete_status.dart';
import '../models/auth_user.dart';
import '../models/google_reauth_status.dart';

abstract class AuthRepository {
  Stream<AuthUser?> get authStateChanges;
  AuthUser? get currentUser;
  Future<AuthUser?> signInWithGoogle();
  Future<GoogleReauthStatus> reauthenticateWithGoogle();
  Future<AuthDeleteStatus> deleteCurrentAccount();
  Future<void> signOut();
  Future<AccountStatus> checkAccountStatus();
}
