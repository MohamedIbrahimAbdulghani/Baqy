import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/arabic_date_helper.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/models/expected_income_received_entry.dart';
import '../../domain/utils/expected_income_calculator.dart';
import '../utils/expected_income_icon_helper.dart';

/// Read-only list of received (and for past archive years, skipped) expected income items.
/// Has NO undo, edit, or delete buttons.
class ExpectedIncomeReceivedSection extends StatelessWidget {
  const ExpectedIncomeReceivedSection({
    super.key,
    required this.entries,
    this.isArchiveMode = false,
    this.onEntryTap,
  });

  final List<ExpectedIncomeReceivedEntry> entries;
  final bool isArchiveMode;
  final ValueChanged<ExpectedIncomeReceivedEntry>? onEntryTap;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final currencyLabel = l10n?.currencyEgp ?? 'جنيه';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isArchiveMode
              ? (l10n?.expectedIncomeArchiveSectionTitle ?? 'سجل السنة')
              : (l10n?.expectedIncomeReceivedSectionTitle ?? 'اتستلم'),
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 18.0,
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 12.0),
        Container(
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
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1.0,
                    thickness: 1.0,
                    indent: 16.0,
                    endIndent: 16.0,
                    color: AppColors.dividers,
                  ),
                _ArchiveEntryRow(
                  entry: entries[i],
                  isArabic: isArabic,
                  currencyLabel: currencyLabel,
                  l10n: l10n,
                  onTap: onEntryTap != null &&
                          (entries[i].receipt.parts.length > 1 ||
                              entries[i].receipt.isClosed)
                      ? () => onEntryTap!(entries[i])
                      : null,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ArchiveEntryRow extends StatelessWidget {
  const _ArchiveEntryRow({
    required this.entry,
    required this.isArabic,
    required this.currencyLabel,
    required this.l10n,
    this.onTap,
  });

  final ExpectedIncomeReceivedEntry entry;
  final bool isArabic;
  final String currencyLabel;
  final AppLocalizations? l10n;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isReceived = entry.receipt.isReceived;
    final isClosed = entry.receipt.isClosed;
    final hasIncome = isReceived || isClosed;
    final amountPiastres = hasIncome
        ? entry.receipt.totalReceivedAmount
        : entry.plannedAmount;
    final amountEgp = amountPiastres ~/ 100;
    final amountStr = NumberFormatter.formatCurrency(
      amountEgp,
      isArabic: isArabic,
    );

    final effectiveDate = ExpectedIncomeCalculator.toCairoCalendarDate(
      hasIncome
          ? (entry.receipt.receivedAt ?? entry.receipt.dueDate)
          : entry.receipt.dueDate,
    );
    final dayStr = isArabic
        ? effectiveDate.day.toArabicDigits()
        : '${effectiveDate.day}';
    final monthStr = ArabicDateHelper.getMonthName(effectiveDate.month);
    final yearStr = isArabic
        ? effectiveDate.year.toArabicDigits()
        : '${effectiveDate.year}';
    final dateStr = '$dayStr $monthStr $yearStr';

    final iconData = ExpectedIncomeIconHelper.resolveIcon(entry.planName);
    final isMultiPartComplete = isReceived && entry.receipt.parts.length > 1;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 14.0),
        child: Row(
        children: [
            Container(
              width: 44.0,
              height: 44.0,
              decoration: BoxDecoration(
                color: hasIncome ? AppColors.lightGreen : AppColors.subtleBox,
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Icon(
                iconData,
                color: hasIncome ? AppColors.mainGreen : AppColors.secondaryText,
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
                  entry.planName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 15.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  dateStr,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8.0),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                hasIncome ? '+$amountStr $currencyLabel' : '$amountStr $currencyLabel',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 15.0,
                  fontWeight: FontWeight.bold,
                  color: hasIncome ? AppColors.darkGreen : AppColors.secondaryText,
                ),
              ),
              if (isClosed) ...[
                const SizedBox(height: 4.0),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 2.0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.subtleBox,
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Text(
                    'اتقفل',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 11.0,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ),
              ] else if (isMultiPartComplete) ...[
                const SizedBox(height: 4.0),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 2.0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lightGreen,
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Text(
                    'اكتمل',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 11.0,
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkGreen,
                    ),
                  ),
                ),
              ] else if (!hasIncome) ...[
                const SizedBox(height: 4.0),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 2.0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.subtleBox,
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Text(
                    l10n?.expectedIncomeSkippedBadge ?? 'تم التخطّي',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 11.0,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
      ),
    );
  }
}
