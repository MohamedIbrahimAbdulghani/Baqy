import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/models/month_remaining.dart';

/// Expandable single row-card displaying the month's debt cash-flow movements
/// between the chart card and the day navigator in MonthDetailsScreen.
class MonthDebtMovementsRow extends StatefulWidget {
  final MonthRemaining remaining;
  final VoidCallback onOpenDebts;

  const MonthDebtMovementsRow({
    super.key,
    required this.remaining,
    required this.onOpenDebts,
  });

  @override
  State<MonthDebtMovementsRow> createState() => _MonthDebtMovementsRowState();
}

class _MonthDebtMovementsRowState extends State<MonthDebtMovementsRow> {
  bool _isExpanded = false;

  static String _formatSignedEgp({
    required int piastres,
    required bool isArabic,
    required String currency,
  }) {
    final absEgp = piastres.abs() ~/ 100;
    final formatted = NumberFormatter.formatCurrency(absEgp, isArabic: isArabic);
    final sign = piastres > 0 ? '+' : (piastres < 0 ? '-' : '');
    return '$sign$formatted $currency';
  }

  static Color _netColor(int piastres) {
    if (piastres > 0) return AppColors.mainGreen;
    if (piastres < 0) return AppColors.errorRed;
    return AppColors.text;
  }

  static String _formatSubtitle({
    required AppLocalizations l10n,
    required MonthRemaining remaining,
    required bool isArabic,
  }) {
    final count = remaining.debtMovementCount > 0
        ? remaining.debtMovementCount
        : (remaining.debtLent > 0 ? 1 : 0) +
            (remaining.debtBorrowed > 0 ? 1 : 0) +
            (remaining.debtRepaidByMe > 0 ? 1 : 0) +
            (remaining.debtReceivedBack > 0 ? 1 : 0);

    if (count == 1) return l10n.monthDebtSubtitleOne;
    if (count == 2) return l10n.monthDebtSubtitleTwo;

    final countText =
        isArabic ? count.toArabicDigits() : count.toString();
    final mod100 = count % 100;
    if (mod100 >= 3 && mod100 <= 10) {
      return l10n.monthDebtSubtitleFew(countText);
    }
    return l10n.monthDebtSubtitleMany(countText);
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.remaining;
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
            child: InkWell(
              onTap: () => setState(() => _isExpanded = !_isExpanded),
              borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44.0),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 14.0,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 44.0,
                              height: 44.0,
                              decoration: BoxDecoration(
                                color: AppColors.subtleButton,
                                borderRadius: BorderRadius.circular(12.0),
                              ),
                              child: Icon(
                                Icons.swap_horiz_rounded,
                                color: AppColors.text,
                                size: 22.0,
                              ),
                            ),
                            const SizedBox(width: 12.0),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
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
                                  const SizedBox(height: 2.0),
                                  Text(
                                    _formatSubtitle(
                                      l10n: l10n,
                                      remaining: remaining,
                                      isArabic: isArabic,
                                    ),
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w400,
                                      color: AppColors.secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10.0),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatSignedEgp(
                              piastres: remaining.debtNet,
                              isArabic: isArabic,
                              currency: currency,
                            ),
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 16.0,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(width: 6.0),
                          AnimatedRotation(
                            turns: _isExpanded ? 0.25 : 0.0,
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              Icons.keyboard_arrow_left_rounded,
                              size: 20.0,
                              color: AppColors.text,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _isExpanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16.0, 2.0, 16.0, 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < rows.length; i++) ...[
                          if (i > 0)
                            Divider(height: 16.0, color: AppColors.dividers),
                          _BreakdownRow(
                            label: rows[i].$1,
                            value: _formatSignedEgp(
                              piastres: rows[i].$2,
                              isArabic: isArabic,
                              currency: currency,
                            ),
                            valueColor: AppColors.text,
                          ),
                        ],
                        Divider(height: 18.0, color: AppColors.dividers),
                        _BreakdownRow(
                          label: l10n.debtSummaryNet,
                          value: _formatSignedEgp(
                            piastres: remaining.debtNet,
                            isArabic: isArabic,
                            currency: currency,
                          ),
                          valueColor: _netColor(remaining.debtNet),
                          isBold: true,
                        ),
                        const SizedBox(height: 14.0),
                        SizedBox(
                          height: 46.0,
                          child: Material(
                            color: AppColors.lightGreen,
                            borderRadius: BorderRadius.circular(12.0),
                            child: InkWell(
                              onTap: widget.onOpenDebts,
                              borderRadius: BorderRadius.circular(12.0),
                              child: Center(
                                child: Text(
                                  l10n.monthDebtOpenDebtsButton,
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 15.0,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.darkGreen,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final bool isBold;

  const _BreakdownRow({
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
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
