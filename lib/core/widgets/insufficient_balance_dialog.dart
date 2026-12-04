import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../constants/app_colors.dart';
import '../theme/app_theme.dart';
import 'package:intl/intl.dart' as intl;

/// Shows a localized, styled popup dialog blocking a deduction/withdrawal
/// that exceeds the user's currently available total balance ("الإجمالي").
abstract final class InsufficientBalanceDialog {
  static String _formatEgpFromPiastres(int piastres) {
    final egp = piastres / 100.0;
    if ((egp - egp.roundToDouble()).abs() < 0.001) {
      return intl.NumberFormat('#,##0', 'en_US').format(egp.round());
    }
    return intl.NumberFormat('#,##0.##', 'en_US').format(egp);
  }

  /// Displays the popup dialog and waits until the user dismisses it.
  static Future<void> show({
    required BuildContext context,
    required int requestedPiastres,
    required int availablePiastres,
    bool isGamaeya = false,
  }) async {
    if (!context.mounted) return;
    final l10n = AppLocalizations.of(context);
    final isRtl = Localizations.localeOf(context).languageCode == 'ar';

    final safeAvailable = math.max(0, availablePiastres);
    final reqStr = _formatEgpFromPiastres(requestedPiastres);
    final availStr = _formatEgpFromPiastres(safeAvailable);

    final String title =
        l10n?.insufficientBalanceTitle ?? 'المبلغ أكبر من الإجمالي المتوفر';

    final String message;
    if (safeAvailable <= 0 && !isGamaeya) {
      message = l10n?.insufficientBalanceZeroMessage(reqStr) ??
          'مينفعش تخصم $reqStr جنيه لأن الإجمالي المتوفر معاك حالياً 0 جنيه. ضيف ميزانية أو دخل الأول.';
    } else if (isGamaeya) {
      message = l10n?.insufficientBalanceGamaeyaMessage(reqStr, availStr) ??
          'مينفعش تسدد قسط الجمعية ($reqStr جنيه) لأن الإجمالي المتوفر معاك حالياً $availStr جنيه بس.';
    } else {
      message = l10n?.insufficientBalanceMessage(reqStr, availStr) ??
          'مينفعش تخصم $reqStr جنيه لأن الإجمالي المتوفر معاك حالياً $availStr جنيه بس.';
    }

    final okLabel = l10n?.okGotIt ?? 'تمام، فهمت';

    await showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          backgroundColor: AppColors.card,
          title: Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: AppColors.coinBronze,
                size: 26,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            message,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 14.5,
              height: 1.5,
              color: AppColors.text,
            ),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.mainGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  okLabel,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
