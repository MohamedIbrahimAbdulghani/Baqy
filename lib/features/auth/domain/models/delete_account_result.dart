enum DeleteAccountStatus {
  success,
  offline,
  reauthCancelled,
  reauthMismatch,
  reauthFailed,
  backupDeletionFailed,
  authDeletionFailed,
}

class DeleteAccountResult {
  const DeleteAccountResult({
    required this.status,
    this.canRetry = false,
  });

  final DeleteAccountStatus status;
  final bool canRetry;

  bool get isSuccess => status == DeleteAccountStatus.success;
}
