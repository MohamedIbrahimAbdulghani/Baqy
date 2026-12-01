import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/models/expected_income_year_summary.dart';

/// Card displaying the selected year's total expected income and 12-month bar chart.
class ExpectedIncomeYearSummaryCard extends StatefulWidget {
  const ExpectedIncomeYearSummaryCard({
    super.key,
    required this.summary,
    required this.canGoBack,
    required this.canGoForward,
    required this.onPreviousYear,
    required this.onNextYear,
  });

  final ExpectedIncomeYearSummary summary;
  final bool canGoBack;
  final bool canGoForward;
  final VoidCallback? onPreviousYear;
  final VoidCallback? onNextYear;

  @override
  State<ExpectedIncomeYearSummaryCard> createState() =>
      _ExpectedIncomeYearSummaryCardState();
}

class _ExpectedIncomeYearSummaryCardState
    extends State<ExpectedIncomeYearSummaryCard> {
  int? _userSelectedMonthIndex;

  int _resolveHighlightedMonthIndex() {
    final months = widget.summary.monthlyTotalsPiastres;
    if (_userSelectedMonthIndex != null &&
        _userSelectedMonthIndex! >= 0 &&
        _userSelectedMonthIndex! < 12) {
      return _userSelectedMonthIndex!;
    }
    var bestIdx = 0;
    var bestVal = -1;
    for (var i = 0; i < 12; i++) {
      if (months[i] > bestVal) {
        bestVal = months[i];
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  String _formatBarTopAmount(int amountPiastres, bool isArabic) {
    final egp = amountPiastres ~/ 100;
    if (egp <= 0) return '';
    if (isArabic && egp >= 1000) {
      final thousands = egp / 1000.0;
      if (egp % 1000 == 0) {
        return '${(egp ~/ 1000).toArabicDigits()} ألف';
      }
      if (egp % 100 == 0) {
        final formatted = thousands.toStringAsFixed(1).replaceAll('.', '٫');
        return '${formatted.toArabicDigits()} ألف';
      }
    }
    return NumberFormatter.formatCurrency(egp, isArabic: isArabic);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final yearStr = isArabic
        ? widget.summary.year.toArabicDigits()
        : widget.summary.year.toString();
    final totalEgp = widget.summary.totalExpectedPiastres ~/ 100;
    final totalFormatted = NumberFormatter.formatCurrency(
      totalEgp,
      isArabic: isArabic,
    );
    final currencyLabel = l10n?.currencyEgp ?? 'جنيه';
    final sourcesCount = widget.summary.sourcesCount;
    final sourcesText = sourcesCount == 1
        ? (l10n?.expectedIncomeSourcesCountOne ?? 'مصدر واحد')
        : (l10n?.expectedIncomeSourcesCount(
              isArabic ? sourcesCount.toArabicDigits() : '$sourcesCount',
            ) ??
            '${sourcesCount.toArabicDigits()} مصادر');

    final months = widget.summary.monthlyTotalsPiastres;
    final maxAmount = months.fold<int>(0, math.max);
    final highlightedIndex = _resolveHighlightedMonthIndex();

    return Container(
      padding: const EdgeInsets.all(18.0),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(
          color: AppColors.subtleBorder,
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: AppColors.isDark ? 0.2 : 0.04),
            blurRadius: 12.0,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top header: year label + total + sources count
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            l10n?.expectedIncomeYearExpectedTitle(yearStr) ??
                                'متوقع تقبضه في $yearStr',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4.0),
                        _YearArrowButton(
                          icon: Icons.chevron_right_rounded,
                          enabled: widget.canGoBack,
                          onTap: widget.canGoBack ? widget.onPreviousYear : null,
                        ),
                        Text(
                          yearStr,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                        _YearArrowButton(
                          icon: Icons.chevron_left_rounded,
                          enabled: widget.canGoForward,
                          onTap: widget.canGoForward ? widget.onNextYear : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      '$totalFormatted $currencyLabel',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 27.0,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkGreen,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: Text(
                  sourcesText,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w500,
                    color: AppColors.secondaryText,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14.0),

          // 12-month bar chart (RTL puts month 1 on the right, 12 on the left)
          SizedBox(
            height: 122.0,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(12, (index) {
                final amount = months[index];
                final isHighlighted = index == highlightedIndex;
                final double barHeight = maxAmount > 0 && amount > 0
                    ? (14.0 + 62.0 * (amount / maxAmount)).clamp(14.0, 76.0)
                    : 14.0;

                final Color barColor;
                if (isHighlighted && amount > 0) {
                  barColor = AppColors.mainGreen;
                } else if (amount > 0) {
                  barColor = AppColors.mainGreen.withValues(alpha: 0.45);
                } else {
                  barColor = AppColors.mainGreen.withValues(alpha: 0.22);
                }

                final monthNumberStr = isArabic
                    ? (index + 1).toArabicDigits()
                    : '${index + 1}';

                final topLabel = isHighlighted && amount > 0
                    ? _formatBarTopAmount(amount, isArabic)
                    : '';

                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      setState(() {
                        _userSelectedMonthIndex = index;
                      });
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (topLabel.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4.0),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                topLabel,
                                maxLines: 1,
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 11.0,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkGreen,
                                ),
                              ),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2.5),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            height: barHeight,
                            decoration: BoxDecoration(
                              color: barColor,
                              borderRadius: BorderRadius.circular(5.0),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6.0),
                        Text(
                          monthNumberStr,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 12.0,
                            fontWeight: isHighlighted
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isHighlighted
                                ? AppColors.darkGreen
                                : AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _YearArrowButton extends StatelessWidget {
  const _YearArrowButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(12.0),
      child: SizedBox(
        width: 44.0,
        height: 44.0,
        child: Icon(
          icon,
          size: 18.0,
          color: enabled
              ? AppColors.text
              : AppColors.secondaryText.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}
