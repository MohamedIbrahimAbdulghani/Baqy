import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/arabic_date_helper.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/models/expected_income_frequency.dart';
import '../../domain/models/expected_income_upcoming_item.dart';
import '../utils/expected_income_icon_helper.dart';

/// Grouped card displaying the "الجاي قريب" list of upcoming/overdue expected income occurrences.
class ExpectedIncomeUpcomingCard extends StatelessWidget {
  const ExpectedIncomeUpcomingCard({
    super.key,
    required this.items,
    required this.onReceiveTap,
    required this.onEditTap,
    required this.onSkipTap,
    required this.onDeleteTap,
    this.onClosePartialTap,
    this.onCardTap,
  });

  final List<ExpectedIncomeUpcomingItem> items;
  final ValueChanged<ExpectedIncomeUpcomingItem> onReceiveTap;
  final ValueChanged<ExpectedIncomeUpcomingItem> onEditTap;
  final ValueChanged<ExpectedIncomeUpcomingItem> onSkipTap;
  final ValueChanged<ExpectedIncomeUpcomingItem> onDeleteTap;
  final ValueChanged<ExpectedIncomeUpcomingItem>? onClosePartialTap;
  final ValueChanged<ExpectedIncomeUpcomingItem>? onCardTap;

  static String frequencyLabel(
    ExpectedIncomeFrequency frequency,
    AppLocalizations? l10n,
  ) {
    switch (frequency) {
      case ExpectedIncomeFrequency.monthly:
        return l10n?.expectedIncomeFreqMonthly ?? 'كل شهر';
      case ExpectedIncomeFrequency.quarterly:
        return l10n?.expectedIncomeFreqQuarterly ?? 'كل ٣ شهور';
      case ExpectedIncomeFrequency.semiannual:
        return l10n?.expectedIncomeFreqSemiannual ?? 'كل ٦ شهور';
      case ExpectedIncomeFrequency.yearly:
        return l10n?.expectedIncomeFreqYearly ?? 'كل سنة';
      case ExpectedIncomeFrequency.once:
        return l10n?.expectedIncomeFreqOnce ?? 'مرة واحدة';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1.0,
                thickness: 1.0,
                indent: 16.0,
                endIndent: 16.0,
                color: AppColors.dividers,
              ),
            _UpcomingRow(
              item: items[i],
              onReceiveTap: () => onReceiveTap(items[i]),
              onEditTap: () => onEditTap(items[i]),
              onSkipTap: () => onSkipTap(items[i]),
              onDeleteTap: () => onDeleteTap(items[i]),
              onClosePartialTap: onClosePartialTap != null
                  ? () => onClosePartialTap!(items[i])
                  : null,
              onCardTap: onCardTap != null ? () => onCardTap!(items[i]) : null,
            ),
          ],
        ],
      ),
    );
  }
}

class _UpcomingRow extends StatelessWidget {
  const _UpcomingRow({
    required this.item,
    required this.onReceiveTap,
    required this.onEditTap,
    required this.onSkipTap,
    required this.onDeleteTap,
    this.onClosePartialTap,
    this.onCardTap,
  });

  final ExpectedIncomeUpcomingItem item;
  final VoidCallback onReceiveTap;
  final VoidCallback onEditTap;
  final VoidCallback onSkipTap;
  final VoidCallback onDeleteTap;
  final VoidCallback? onClosePartialTap;
  final VoidCallback? onCardTap;

  String _localizedMonthName(int month, AppLocalizations? l10n, bool isArabic) {
    if (l10n != null && !isArabic) {
      switch (month) {
        case 1:
          return l10n.monthJan;
        case 2:
          return l10n.monthFeb;
        case 3:
          return l10n.monthMar;
        case 4:
          return l10n.monthApr;
        case 5:
          return l10n.monthMay;
        case 6:
          return l10n.monthJun;
        case 7:
          return l10n.monthJul;
        case 8:
          return l10n.monthAug;
        case 9:
          return l10n.monthSep;
        case 10:
          return l10n.monthOct;
        case 11:
          return l10n.monthNov;
        case 12:
          return l10n.monthDec;
      }
    }
    return ArabicDateHelper.getMonthName(month);
  }

  ({String text, Color bg, Color fg}) _statusBadge(
    BuildContext context,
    AppLocalizations? l10n,
  ) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final overdueDays = item.overdueDays;

    if (!item.canReceive) {
      final monthName = _localizedMonthName(item.dueDate.month, l10n, isArabic);
      return (
        text: l10n?.expectedIncomeComingInMonth(monthName) ??
            'جاي في $monthName',
        bg: AppColors.subtleBox,
        fg: AppColors.secondaryText,
      );
    }

    if (overdueDays > 0) {
      final daysStr = isArabic ? overdueDays.toArabicDigits() : '$overdueDays';
      final String text;
      if (overdueDays == 1) {
        text = l10n?.expectedIncomeOverdueOneDay ?? 'متأخر يوم';
      } else if (overdueDays == 2) {
        text = l10n?.expectedIncomeOverdueTwoDays ?? 'متأخر يومين';
      } else if (overdueDays <= 10) {
        text = l10n?.expectedIncomeOverdueFewDays(daysStr) ?? 'متأخر $daysStr أيام';
      } else {
        text = l10n?.expectedIncomeOverdueManyDays(daysStr) ?? 'متأخر $daysStr يوم';
      }
      return (
        text: text,
        bg: AppColors.isDark ? const Color(0xFF2D2316) : const Color(0xFFFDF4E3),
        fg: AppColors.isDark ? const Color(0xFFF2BE5A) : const Color(0xFFB88226),
      );
    }

    if (overdueDays == 0) {
      return (
        text: l10n?.expectedIncomeDueToday ?? 'النهاردة',
        bg: AppColors.lightGreen,
        fg: AppColors.darkGreen,
      );
    }

    final daysUntil = item.daysUntilDue;
    if (daysUntil == 1) {
      return (
        text: l10n?.expectedIncomeDueTomorrow ?? 'بكرة',
        bg: AppColors.lightGreen,
        fg: AppColors.darkGreen,
      );
    }

    if (daysUntil <= 7) {
      final daysStr = isArabic ? daysUntil.toArabicDigits() : '$daysUntil';
      return (
        text: l10n?.expectedIncomeDueInDays(daysStr) ?? 'بعد $daysStr أيام',
        bg: AppColors.lightGreen,
        fg: AppColors.darkGreen,
      );
    }

    final due = item.dueDate;
    final dayStr = isArabic ? due.day.toArabicDigits() : '${due.day}';
    final monthStr = ArabicDateHelper.getMonthName(due.month);
    final yearStr = isArabic ? due.year.toArabicDigits() : '${due.year}';
    return (
      text: '$dayStr $monthStr $yearStr',
      bg: AppColors.subtleBox,
      fg: AppColors.secondaryText,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final plan = item.plan;
    final iconData = ExpectedIncomeIconHelper.resolveIcon(plan.name);
    final amountStr = NumberFormatter.formatCurrency(
      plan.amountEgp,
      isArabic: isArabic,
    );
    final currencyLabel = l10n?.currencyEgp ?? 'جنيه';
    final freqText = ExpectedIncomeUpcomingCard.frequencyLabel(
      plan.frequency,
      l10n,
    );

    final isPartial = item.hasPartialReceipts;
    final progress = plan.amount > 0
        ? (item.receivedAmount / plan.amount).clamp(0.0, 1.0)
        : 0.0;
    final receivedStr = NumberFormatter.formatCurrency(
      item.receivedEgp,
      isArabic: isArabic,
    );
    final remainingStr = NumberFormatter.formatCurrency(
      item.remainingEgp,
      isArabic: isArabic,
    );

    String? remainingChipText;
    if (isPartial && item.remainingDueDate != null) {
      final rd = item.remainingDueDate!;
      final dStr = isArabic ? rd.day.toArabicDigits() : '${rd.day}';
      final mStr = ArabicDateHelper.getMonthName(rd.month);
      remainingChipText = 'الباقي $dStr $mStr';
    }

    final badge = isPartial ? null : _statusBadge(context, l10n);

    return InkWell(
      onTap: isPartial ? onCardTap : null,
      borderRadius: BorderRadius.circular(20.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 14.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Icon badge (Start in RTL)
                Container(
                  width: 44.0,
                  height: 44.0,
                  decoration: BoxDecoration(
                    color: AppColors.lightGreen,
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Icon(
                    iconData,
                    color: AppColors.mainGreen,
                    size: 22.0,
                  ),
                ),
                const SizedBox(width: 12.0),

                // Name, amount · frequency, optional status chip (when not partial)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        plan.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 16.0,
                          fontWeight: FontWeight.bold,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        '$amountStr $currencyLabel · $freqText',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 13.0,
                          fontWeight: FontWeight.w500,
                          color: AppColors.secondaryText,
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(height: 8.0),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10.0,
                            vertical: 4.0,
                          ),
                          decoration: BoxDecoration(
                            color: badge.bg,
                            borderRadius: BorderRadius.circular(10.0),
                          ),
                          child: Text(
                            badge.text,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 12.0,
                              fontWeight: FontWeight.w600,
                              color: badge.fg,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8.0),

                // "استلمت" button + 3-dot menu
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (item.canReceive)
                      OutlinedButton(
                        onPressed: onReceiveTap,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.darkGreen,
                          side: const BorderSide(
                            color: AppColors.mainGreen,
                            width: 1.2,
                          ),
                          minimumSize: const Size(44.0, 44.0),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14.0,
                            vertical: 8.0,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.0),
                          ),
                        ),
                        child: Text(
                          l10n?.expectedIncomeReceivedButton ?? 'استلمت',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 14.0,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkGreen,
                          ),
                        ),
                      ),
                    PopupMenuButton<String>(
                      icon: Icon(
                        Icons.more_vert_rounded,
                        color: AppColors.secondaryText,
                        size: 20.0,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 44.0,
                        minHeight: 44.0,
                      ),
                      color: AppColors.card,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.0),
                      ),
                      onSelected: (value) {
                        if (value == 'edit') {
                          onEditTap();
                        } else if (value == 'skip') {
                          onSkipTap();
                        } else if (value == 'close_partial') {
                          onClosePartialTap?.call();
                        } else if (value == 'delete') {
                          onDeleteTap();
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem<String>(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18.0, color: AppColors.text),
                              const SizedBox(width: 10.0),
                              Text(
                                l10n?.expectedIncomeMenuEdit ?? 'تعديل',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  color: AppColors.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isPartial)
                          PopupMenuItem<String>(
                            value: 'close_partial',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.lock_outline_rounded,
                                  size: 18.0,
                                  color: AppColors.secondaryText,
                                ),
                                const SizedBox(width: 10.0),
                                Text(
                                  'مش هستلم الباقي',
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    color: AppColors.text,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else ...[
                          PopupMenuItem<String>(
                            value: 'skip',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.skip_next_rounded,
                                  size: 18.0,
                                  color: AppColors.secondaryText,
                                ),
                                const SizedBox(width: 10.0),
                                Text(
                                  l10n?.expectedIncomeMenuSkip ?? 'تخطّي هذه المرة',
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    color: AppColors.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuItem<String>(
                            value: 'delete',
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18.0,
                                  color: AppColors.errorRed,
                                ),
                                const SizedBox(width: 10.0),
                                Text(
                                  l10n?.expectedIncomeMenuDelete ?? 'حذف',
                                  style: const TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    color: AppColors.errorRed,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ],
            ),

            // Progress bar & summary line when partial receipts exist
            if (isPartial) ...[
              const SizedBox(height: 12.0),
              ClipRRect(
                borderRadius: BorderRadius.circular(4.0),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6.0,
                  backgroundColor: AppColors.progressTrack,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.mainGreen),
                ),
              ),
              const SizedBox(height: 8.0),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'استلمت ',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 13.0,
                              color: AppColors.secondaryText,
                            ),
                          ),
                          TextSpan(
                            text: receivedStr,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 13.0,
                              fontWeight: FontWeight.bold,
                              color: AppColors.darkGreen,
                            ),
                          ),
                          TextSpan(
                            text: ' · متبقي ',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 13.0,
                              color: AppColors.secondaryText,
                            ),
                          ),
                          TextSpan(
                            text: remainingStr,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 13.0,
                              fontWeight: FontWeight.bold,
                              color: AppColors.text,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (remainingChipText != null) ...[
                    const SizedBox(width: 8.0),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10.0,
                        vertical: 4.0,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.subtleButton,
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      child: Text(
                        remainingChipText,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
