import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';

class KeyRecoveryDialog extends StatelessWidget {
  const KeyRecoveryDialog({
    super.key,
    required this.onRestoreConfirmed,
    required this.onLater,
  });

  final VoidCallback onRestoreConfirmed;
  final VoidCallback onLater;

  static bool isShowing = false;

  static Future<void> show({
    required BuildContext context,
    required VoidCallback onRestoreConfirmed,
    required VoidCallback onLater,
  }) async {
    if (isShowing) return;
    isShowing = true;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true,
        builder: (dialogCtx) {
          return PopScope(
            canPop: false,
            child: KeyRecoveryDialog(
              onRestoreConfirmed: () {
                Navigator.of(dialogCtx, rootNavigator: true).pop();
                onRestoreConfirmed();
              },
              onLater: () {
                Navigator.of(dialogCtx, rootNavigator: true).pop();
                onLater();
              },
            ),
          );
        },
      );
    } finally {
      isShowing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = l10n?.dbKeyErrorDialogTitle ?? 'مش قادرين نفتح بياناتك على الموبايل ده';
    final body = l10n?.dbKeyErrorDialogBody ??
        'لو عندك نسخة احتياطية على حسابك تقدر تسترجعها. بياناتك القديمة على الموبايل مش هتتمسح.';
    final restoreBtn = l10n?.dbKeyErrorRestoreButton ?? 'استرجاع من النسخة الاحتياطية';
    final laterBtn = l10n?.dbKeyErrorLaterButton ?? 'لاحقاً';

    return AlertDialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        title,
        textAlign: TextAlign.right,
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontWeight: FontWeight.w700,
          fontSize: 18,
          color: AppColors.text,
        ),
      ),
      content: Text(
        body,
        textAlign: TextAlign.right,
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 15,
          color: AppColors.secondaryText,
          height: 1.5,
        ),
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(
          onPressed: onLater,
          child: Text(
            laterBtn,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              color: AppColors.secondaryText,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: onRestoreConfirmed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.mainGreen,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          child: Text(
            restoreBtn,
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
