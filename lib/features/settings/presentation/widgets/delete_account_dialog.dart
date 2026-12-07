import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/action_feedback_dialog.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/domain/models/delete_account_result.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../backup/presentation/providers/backup_providers.dart';
import '../../../expenses/presentation/providers/expense_providers.dart';
import '../../../security/presentation/providers/security_providers.dart';
import '../../../shell/presentation/providers/tab_provider.dart';

class DeleteAccountDialog extends ConsumerStatefulWidget {
  const DeleteAccountDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const DeleteAccountDialog(),
    );
  }

  @override
  ConsumerState<DeleteAccountDialog> createState() =>
      _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends ConsumerState<DeleteAccountDialog> {
  final TextEditingController _confirmController = TextEditingController();
  bool _isDeleting = false;
  bool _canConfirm = false;
  String? _errorMessage;
  bool _canRetry = false;

  static const Color _dangerRed = Color(0xFFD9534F);

  @override
  void initState() {
    super.initState();
    _confirmController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _confirmController.removeListener(_onTextChanged);
    _confirmController.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final matches = _confirmController.text.trim() == 'حذف';
    if (matches != _canConfirm) {
      setState(() {
        _canConfirm = matches;
      });
    }
  }

  String _mapError(DeleteAccountStatus status, AppLocalizations? l10n) {
    switch (status) {
      case DeleteAccountStatus.offline:
        return l10n?.deleteAccountOfflineError ??
            'محتاج إنترنت علشان تحذف الحساب';
      case DeleteAccountStatus.reauthCancelled:
        return l10n?.deleteAccountReauthCancelled ??
            'تم إلغاء التحقق. لم يتم حذف الحساب.';
      case DeleteAccountStatus.reauthMismatch:
        return l10n?.deleteAccountReauthMismatch ??
            'الحساب المختار مختلف عن الحساب المسجل حالياً. يُرجى اختيار نفس حساب جوجل.';
      case DeleteAccountStatus.reauthFailed:
        return l10n?.deleteAccountReauthFailed ??
            'تعذر التحقق من حساب جوجل. لم يتم حذف الحساب.';
      case DeleteAccountStatus.backupDeletionFailed:
        return l10n?.deleteAccountBackupFailed ??
            'تعذر حذف النسخة الاحتياطية من السحابة. تقدر تحاول تاني.';
      case DeleteAccountStatus.authDeletionFailed:
        return l10n?.deleteAccountAuthFailed ??
            'تعذر حذف الحساب. تأكد من الإنترنت وحاول تاني.';
      case DeleteAccountStatus.success:
        return '';
    }
  }

  Future<void> _executeDelete() async {
    if (_isDeleting || !_canConfirm) return;
    final l10n = AppLocalizations.of(context);

    setState(() {
      _isDeleting = true;
      _errorMessage = null;
      _canRetry = false;
    });

    final useCase = ref.read(deleteAccountUseCaseProvider);
    final result = await useCase.execute();

    if (!mounted) return;

    if (!result.isSuccess) {
      setState(() {
        _isDeleting = false;
        _errorMessage = _mapError(result.status, l10n);
        _canRetry = result.canRetry;
      });
      return;
    }

    // Reset in-memory state to fresh-install defaults
    isSigningOut = true;
    try {
      ref.read(activeUserIdProvider.notifier).setUserId(null);
      ref.read(lastBackupTimeProvider.notifier).update(null);
      ref.read(hasAutoOpenedBudgetForMonthProvider.notifier).reset();
      ref.read(tabIndexProvider.notifier).selectTab(0);
      ref.read(isAppLockedProvider.notifier).unlock();
      ref.invalidate(securitySettingsProvider);
      appAuthNotifier.notifyAuthChanged();
    } finally {
      isSigningOut = false;
    }

    final router = GoRouter.maybeOf(context);
    final feedbackContext = rootNavigatorKey.currentContext ??
        Navigator.of(context, rootNavigator: true).context;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

    final successText =
        l10n?.deleteAccountSuccess ?? 'تم حذف حسابك وكل بياناتك بنجاح';
    if (feedbackContext.mounted) {
      await ActionFeedbackDialog.show(
        context: feedbackContext,
        type: ActionFeedbackType.deleted,
        title: successText,
        subtitle: '',
      );
    }

    if (router != null) {
      router.go('/sign-in');
    } else {
      appRouter.go('/sign-in');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopScope(
      canPop: !_isDeleting,
      child: AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _dangerRed.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_forever_rounded,
                color: _dangerRed,
                size: 24,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n?.deleteAccountDialogTitle ?? 'حذف الحساب نهائياً؟',
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _dangerRed,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n?.deleteAccountDialogBody ??
                    'لما تحذف حسابك، هيتم مسح الحاجات دي نهائياً:\n'
                        '• النسخة الاحتياطية على السحابة\n'
                        '• ربط حساب جوجل بالتطبيق\n'
                        '• كل البيانات على الموبايل (المصاريف، الدخل، الديون، الأهداف، الجمعية، الاشتراكات، الإعدادات، ورمز المرور PIN)\n\n'
                        'الإجراء ده نهائي ومش هينفع ترجع فيه.',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13.5,
                  height: 1.5,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _confirmController,
                enabled: !_isDeleting,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
                decoration: InputDecoration(
                  hintText: l10n?.deleteAccountTypeHint ?? 'اكتب كلمة "حذف" للتأكيد',
                  hintStyle: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13,
                    color: AppColors.secondaryText,
                  ),
                  filled: true,
                  fillColor: AppColors.subtleButton,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.dividers),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.dividers),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _dangerRed, width: 1.5),
                  ),
                ),
              ),
              if (_isDeleting) ...[
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: _dangerRed,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        l10n?.deleteAccountProgress ??
                            'جاري حذف الحساب وكل البيانات...',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 13,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _dangerRed.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _dangerRed.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 13,
                      color: _dangerRed,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isDeleting ? null : () => Navigator.of(context).pop(),
            child: Text(
              l10n?.cancel ?? 'إلغاء',
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontWeight: FontWeight.w600,
                color: AppColors.secondaryText,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: (!_canConfirm || _isDeleting) ? null : _executeDelete,
            style: ElevatedButton.styleFrom(
              backgroundColor: _dangerRed,
              disabledBackgroundColor: _dangerRed.withValues(alpha: 0.3),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              _canRetry
                  ? (l10n?.retry ?? 'إعادة المحاولة')
                  : (l10n?.deleteAccountConfirmButton ?? 'حذف الحساب نهائياً'),
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
