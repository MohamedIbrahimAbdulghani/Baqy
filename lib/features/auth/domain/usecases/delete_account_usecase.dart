import '../../domain/models/auth_delete_status.dart';
import '../../domain/models/delete_account_result.dart';
import '../../domain/models/google_reauth_status.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../../backup/domain/repositories/backup_repository.dart';

class DeleteAccountUseCase {
  const DeleteAccountUseCase({
    required this._authRepository,
    required this._backupRepository,
    required this._isOnline,
    required this._stopAutoBackupAndCloseDb,
    required this._wipeLocalData,
  });

  final AuthRepository _authRepository;
  final BackupRepository _backupRepository;
  final Future<bool> Function() _isOnline;
  final Future<void> Function() _stopAutoBackupAndCloseDb;
  final Future<void> Function() _wipeLocalData;

  Future<DeleteAccountResult> execute() async {
    // a. Check internet
    final online = await _isOnline();
    if (!online) {
      return const DeleteAccountResult(status: DeleteAccountStatus.offline);
    }

    final currentUser = _authRepository.currentUser;
    if (currentUser == null) {
      return const DeleteAccountResult(
        status: DeleteAccountStatus.reauthFailed,
      );
    }

    // b. Re-authenticate with the SAME signed-in Google account
    final reauthStatus = await _authRepository.reauthenticateWithGoogle();
    switch (reauthStatus) {
      case GoogleReauthStatus.success:
        break;
      case GoogleReauthStatus.cancelled:
        return const DeleteAccountResult(
          status: DeleteAccountStatus.reauthCancelled,
        );
      case GoogleReauthStatus.accountMismatch:
        return const DeleteAccountResult(
          status: DeleteAccountStatus.reauthMismatch,
        );
      case GoogleReauthStatus.notSignedIn:
      case GoogleReauthStatus.failed:
        return const DeleteAccountResult(
          status: DeleteAccountStatus.reauthFailed,
        );
    }

    // c. Delete cloud backup under users/{uid}/backup
    try {
      await _backupRepository.deleteCloudBackupStrict(currentUser.uid);
    } catch (_) {
      return const DeleteAccountResult(
        status: DeleteAccountStatus.backupDeletionFailed,
        canRetry: true,
      );
    }

    // d. Delete Firebase Auth user (with 1 re-auth retry on requires-recent-login)
    var authDeleteStatus = await _authRepository.deleteCurrentAccount();
    if (authDeleteStatus == AuthDeleteStatus.requiresRecentLogin) {
      final retryReauth = await _authRepository.reauthenticateWithGoogle();
      if (retryReauth != GoogleReauthStatus.success) {
        return const DeleteAccountResult(
          status: DeleteAccountStatus.authDeletionFailed,
          canRetry: true,
        );
      }
      authDeleteStatus = await _authRepository.deleteCurrentAccount();
    }

    if (authDeleteStatus != AuthDeleteStatus.success) {
      return const DeleteAccountResult(
        status: DeleteAccountStatus.authDeletionFailed,
        canRetry: true,
      );
    }

    // e. Stop auto-backup listener & close DB BEFORE deleting local data
    await _stopAutoBackupAndCloseDb();
    await _wipeLocalData();

    // f. Sign out from Google and Firebase
    try {
      await _authRepository.signOut();
    } catch (_) {}

    return const DeleteAccountResult(status: DeleteAccountStatus.success);
  }
}
