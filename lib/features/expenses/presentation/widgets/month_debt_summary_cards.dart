import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/models/month_remaining.dart';

String _formatSignedEgp({
  required int piastres,
  required bool isArabic,
  required String currency,
  bool forcePlus = true,
}) {
  final absEgp = piastres.abs() ~/ 100;
  final formatted = NumberFormatter.formatCurrency(absEgp, isArabic: isArabic);
  final sign = piastres > 0
      ? (forcePlus ? '+' : '')
      : (piastres < 0 ? '-' : '');
  return '$sign$formatted $currency';
}

Color _signedAmountColor(int piastres) {
  if (piastres > 0) return AppColors.mainGreen;
  if (piastres < 0) return AppColors.errorRed;
  return AppColors.text;
}

class MonthDebtMovementsCard extends StatelessWidget {
  final MonthRemaining remaining;
  final VoidCallback onTap;

  const MonthDebtMovementsCard({
    super.key,
    required this.remaining,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (!remaining.hasDebtMovement) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final currency = l10n.currencyEgp;

    final rows = <(String, int)>[
      if (remaining.debtLent > 0) (l10n.debtSummaryLent, -remaining.debtLent),
      if (remaining.debtBorrowed > 0)
        (l10n.debtSummaryBorrowed, remaining.debtBorrowed),
      if (remaining.debtRepaidByMe > 0)
        (l10n.debtSummaryRepaid, -remaining.debtRepaidByMe),
      if (remaining.debtReceivedBack > 0)
        (l10n.debtSummaryReceivedBack, remaining.debtReceivedBack),
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        boxShadow: AppDimensions.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44.0),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.debtMovementCardTitle,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 16.0,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 14.0,
                        color: AppColors.secondaryText,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12.0),
                  for (final entry in rows) ...[
                    _SummaryRow(
                      label: entry.$1,
                      value: _formatSignedEgp(
                        piastres: entry.$2,
                        isArabic: isArabic,
                        currency: currency,
                      ),
                      valueColor: AppColors.text,
                    ),
                    const SizedBox(height: 8.0),
                  ],
                  Divider(height: 16.0, color: AppColors.dividers),
                  _SummaryRow(
                    label: l10n.debtSummaryNet,
                    value: _formatSignedEgp(
                      piastres: remaining.debtNet,
                      isArabic: isArabic,
                      currency: currency,
                    ),
                    valueColor: _signedAmountColor(remaining.debtNet),
                    isBold: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MonthMoneySummaryCard extends StatelessWidget {
  final MonthRemaining remaining;

  const MonthMoneySummaryCard({
    super.key,
    required this.remaining,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final currency = l10n.currencyEgp;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        boxShadow: AppDimensions.cardShadow,
      ),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.monthMoneySummaryTitle,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 12.0),
          _SummaryRow(
            label: l10n.totalBudget,
            value: _formatSignedEgp(
              piastres: remaining.monthMoney,
              isArabic: isArabic,
              currency: currency,
              forcePlus: false,
            ),
            valueColor: AppColors.text,
          ),
          const SizedBox(height: 8.0),
          _SummaryRow(
            label: l10n.spent,
            value: _formatSignedEgp(
              piastres: -remaining.expenses,
              isArabic: isArabic,
              currency: currency,
            ),
            valueColor: AppColors.text,
          ),
          if (remaining.hasDebtMovement) ...[
            const SizedBox(height: 8.0),
            _SummaryRow(
              label: l10n.debtMovementCardTitle,
              value: _formatSignedEgp(
                piastres: remaining.debtNet,
                isArabic: isArabic,
                currency: currency,
              ),
              valueColor: _signedAmountColor(remaining.debtNet),
            ),
          ],
          Divider(height: 16.0, color: AppColors.dividers),
          _SummaryRow(
            label: l10n.remaining,
            value: _formatSignedEgp(
              piastres: remaining.remaining,
              isArabic: isArabic,
              currency: currency,
              forcePlus: false,
            ),
            valueColor: remaining.remaining >= 0
                ? AppColors.mainGreen
                : AppColors.errorRed,
            isBold: true,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final bool isBold;

  const _SummaryRow({
    required this.label,
    required this.value,
    required this.valueColor,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: isBold ? 15.0 : 14.0,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: isBold ? AppColors.text : AppColors.secondaryText,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: isBold ? 15.0 : 14.0,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
