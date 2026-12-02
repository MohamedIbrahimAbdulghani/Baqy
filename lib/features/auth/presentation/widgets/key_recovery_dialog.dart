import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';

class KeyRecoveryDialog extends StatefulWidget {
  const KeyRecoveryDialog({
    super.key,
    required this.onRestoreConfirmed,
    required this.onLater,
  });

  final FutureOr<void> Function() onRestoreConfirmed;
  final FutureOr<void> Function() onLater;

  static bool isShowing = false;

  /// Returns `true` if recovery succeeded, `false` if the user chose later / back to sign-in.
  static Future<bool> show({
    required BuildContext context,
    required FutureOr<void> Function() onRestoreConfirmed,
    required FutureOr<void> Function() onLater,
  }) async {
    if (isShowing) return false;
    isShowing = true;
    try {
      final result = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true,
        builder: (dialogCtx) {
          return PopScope(
            canPop: false,
            child: KeyRecoveryDialog(
              onRestoreConfirmed: onRestoreConfirmed,
              onLater: onLater,
            ),
          );
        },
      );
      return result ?? false;
    } finally {
      isShowing = false;
    }
  }

  @override
  State<KeyRecoveryDialog> createState() => _KeyRecoveryDialogState();
}

class _KeyRecoveryDialogState extends State<KeyRecoveryDialog> {
  bool _isLoading = false;
  bool _hasError = false;

  Future<void> _handleRestore() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      await widget.onRestoreConfirmed();
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(true);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  Future<void> _handleLater() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
    });

    try {
      await widget.onLater();
    } finally {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title =
        l10n?.dbKeyErrorDialogTitle ?? 'مش قادرين نفتح بياناتك على الموبايل ده';
    final body = l10n?.dbKeyErrorDialogBody ??
        'لو عندك نسخة احتياطية على حسابك تقدر تسترجعها. بياناتك القديمة على الموبايل مش هتتمسح.';
    final restoringText =
        l10n?.backupRestoringProgress ?? 'بنسترجع بياناتك...';
    final restoreFailedText = l10n?.dbKeyErrorRestoreFailed ??
        'مقدرتش أسترجع بياناتك دلوقتي. تأكد من الاتصال بالإنترنت وحاول تاني.';
    final restoreBtn =
        l10n?.dbKeyErrorRestoreButton ?? 'استرجاع من النسخة الاحتياطية';
    final retryBtn = l10n?.dbKeyErrorRetryButton ?? 'حاول تاني';
    final laterBtn = l10n?.dbKeyErrorLaterButton ?? 'لاحقاً';
    final backToSignInBtn =
        l10n?.dbKeyErrorBackToSignInButton ?? 'الرجوع لتسجيل الدخول';

    return AlertDialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        title,
        textAlign: TextAlign.start,
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontWeight: FontWeight.w700,
          fontSize: 18,
          color: AppColors.text,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _hasError ? restoreFailedText : body,
            textAlign: TextAlign.start,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 15,
              color: _hasError ? AppColors.errorRed : AppColors.secondaryText,
              height: 1.5,
            ),
          ),
          if (_isLoading) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.mainGreen,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    restoringText,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(
          onPressed: _isLoading ? null : _handleLater,
          child: Text(
            _hasError ? backToSignInBtn : laterBtn,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              color: AppColors.secondaryText,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _handleRestore,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.mainGreen,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          child: Text(
            _hasError ? retryBtn : restoreBtn,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
      ],
    );
  }
}
