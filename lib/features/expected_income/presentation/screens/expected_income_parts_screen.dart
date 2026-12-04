import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/arabic_date_helper.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../core/widgets/action_feedback_dialog.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/models/expected_income_plan.dart';
import '../../domain/models/expected_income_receipt.dart';
import '../../domain/models/expected_income_upcoming_item.dart';
import '../../domain/utils/expected_income_calculator.dart';
import '../providers/expected_income_providers.dart';
import '../widgets/receive_expected_income_sheet.dart';

class ExpectedIncomePartsArgs {
  const ExpectedIncomePartsArgs({
    required this.planId,
    required this.dueDate,
  });

  final int planId;
  final DateTime dueDate;
}

/// Detail screen showing all received parts and pending remainder for a single expected income occurrence.
class ExpectedIncomePartsScreen extends ConsumerWidget {
  const ExpectedIncomePartsScreen({
    super.key,
    required this.args,
  });

  final ExpectedIncomePartsArgs args;

  String _formatDate(DateTime utcDate, bool isArabic) {
    final cal = ExpectedIncomeCalculator.toCairoCalendarDate(utcDate);
    final dayStr = isArabic ? cal.day.toArabicDigits() : '${cal.day}';
    final monthStr = ArabicDateHelper.getMonthName(cal.month);
    final yearStr = isArabic ? cal.year.toArabicDigits() : '${cal.year}';
    return '$dayStr $monthStr $yearStr';
  }

  Future<void> _openReceiveSheet(
    BuildContext context,
    ExpectedIncomeUpcomingItem item,
  ) async {
    final l10n = AppLocalizations.of(context);
    final receiptId = await ReceiveExpectedIncomeSheet.show(
      context: context,
      item: item,
    );
    if (receiptId == null || !context.mounted) return;

    final targetContext =
        rootNavigatorKey.currentContext ?? (context.mounted ? context : null);
    if (targetContext != null && targetContext.mounted) {
      await ActionFeedbackDialog.show(
        context: targetContext,
        type: ActionFeedbackType.paymentRecorded,
        title: l10n?.expectedIncomeReceivedSuccess(item.plan.name) ??
            'تم تسجيل استلام ${item.plan.name}',
        subtitle: l10n?.expectedIncomePlanningNote ??
            'تمت إضافة المبلغ إلى دخل الشهر.',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final currencyLabel = l10n?.currencyEgp ?? 'جنيه';
    final now = ref.watch(expectedIncomeClockProvider)();
    final plans = ref.watch(expectedIncomePlansStreamProvider).value ?? const [];
    final receipts = ref.watch(expectedIncomeReceiptsStreamProvider).value ?? const [];

    ExpectedIncomePlan? plan;
    for (final p in plans) {
      if (p.id == args.planId) {
        plan = p;
        break;
      }
    }

    final targetDue = ExpectedIncomeCalculator.toCairoCalendarDate(args.dueDate);
    ExpectedIncomeReceipt? receipt;
    for (final r in receipts) {
      if (r.planId == args.planId &&
          ExpectedIncomeCalculator.toCairoCalendarDate(r.dueDate) == targetDue) {
        receipt = r;
        break;
      }
    }

    if (plan == null) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: const SafeArea(child: SizedBox.shrink()),
        ),
      );
    }

    final totalPiastres = plan.amount;
    final receivedPiastres = receipt?.totalReceivedAmount ?? 0;
    final isClosed = receipt?.isClosed ?? false;
    final isComplete = receipt != null && receipt.isReceived;
    final remainingPiastres =
        (isComplete || isClosed) ? 0 : math.max(0, totalPiastres - receivedPiastres);
    final parts = receipt?.parts ?? const [];
    final progress = totalPiastres > 0
        ? (receivedPiastres / totalPiastres).clamp(0.0, 1.0)
        : 0.0;
    final percentInt = (progress * 100).round();
    final percentStr = isArabic ? percentInt.toArabicDigits() : '$percentInt';

    final yearStr =
        isArabic ? targetDue.year.toArabicDigits() : '${targetDue.year}';
    final totalStr = NumberFormatter.formatCurrency(
      totalPiastres ~/ 100,
      isArabic: isArabic,
    );
    final receivedStr = NumberFormatter.formatCurrency(
      receivedPiastres ~/ 100,
      isArabic: isArabic,
    );
    final remainingStr = NumberFormatter.formatCurrency(
      remainingPiastres ~/ 100,
      isArabic: isArabic,
    );

    final cairoToday = ExpectedIncomeCalculator.toCairoCalendarDate(now);
    final overdueDays = cairoToday.difference(targetDue).inDays;
    final canReceive = !plan.isDeleted &&
        !isComplete &&
        !isClosed &&
        ExpectedIncomeCalculator.isDueInCurrentOrPastCairoMonth(
          targetDue,
          now: now,
        );

    final upcomingItem = ExpectedIncomeUpcomingItem(
      plan: plan,
      dueDate: targetDue,
      overdueDays: overdueDays,
      canReceive: canReceive,
      receivedAmount: receivedPiastres,
      remainingDueDate: receipt?.nextDueDate != null
          ? ExpectedIncomeCalculator.toCairoCalendarDate(receipt!.nextDueDate!)
          : null,
      parts: parts,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top bar: back button, plan name, occurrence year
              Padding(
                padding: const EdgeInsets.fromLTRB(20.0, 12.0, 12.0, 10.0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        final router = GoRouter.maybeOf(context);
                        if (router != null && router.canPop()) {
                          router.pop();
                        } else if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        }
                      },
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20.0,
                        color: AppColors.text,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 44.0,
                        minHeight: 44.0,
                      ),
                    ),
                    const SizedBox(width: 4.0),
                    Expanded(
                      child: Text(
                        plan.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 22.0,
                          fontWeight: FontWeight.bold,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    Text(
                      yearStr,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 15.0,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkGreen,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20.0, 6.0, 20.0, 28.0),
                  children: [
                    // Summary Card
                    Container(
                      padding: const EdgeInsets.all(18.0),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(20.0),
                        border: Border.all(color: AppColors.subtleBorder),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: AppColors.isDark ? 0.2 : 0.04,
                            ),
                            blurRadius: 12.0,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'الإجمالي',
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 13.0,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.secondaryText,
                                      ),
                                    ),
                                    const SizedBox(height: 2.0),
                                    Text(
                                      '$totalStr $currencyLabel',
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 27.0,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.text,
                                        height: 1.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isClosed)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10.0,
                                    vertical: 4.0,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.subtleBox,
                                    borderRadius: BorderRadius.circular(10.0),
                                  ),
                                  child: Text(
                                    'اتقفل',
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.secondaryText,
                                    ),
                                  ),
                                )
                              else if (isComplete)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10.0,
                                    vertical: 4.0,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.lightGreen,
                                    borderRadius: BorderRadius.circular(10.0),
                                  ),
                                  child: Text(
                                    'اكتمل',
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.darkGreen,
                                    ),
                                  ),
                                )
                              else
                                Text(
                                  '%$percentStr اتستلم',
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 13.0,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.secondaryText,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12.0),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4.0),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 7.0,
                              backgroundColor: AppColors.progressTrack,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.mainGreen,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10.0),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text.rich(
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
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.darkGreen,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'متبقي ',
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
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.text,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22.0),

                    // Section Title
                    Text(
                      'الأجزاء',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 17.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 10.0),

                    // Parts + Pending Remainder Card
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(20.0),
                        border: Border.all(color: AppColors.subtleBorder),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: AppColors.isDark ? 0.2 : 0.04,
                            ),
                            blurRadius: 12.0,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < parts.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1.0,
                                thickness: 1.0,
                                indent: 16.0,
                                endIndent: 16.0,
                                color: AppColors.dividers,
                              ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16.0,
                                vertical: 14.0,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      _formatDate(parts[i].receivedAt, isArabic),
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 15.0,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.text,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8.0),
                                  Text(
                                    '+${NumberFormatter.formatCurrency(parts[i].amountEgp, isArabic: isArabic)} $currencyLabel',
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.darkGreen,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (!isComplete && !isClosed && remainingPiastres > 0) ...[
                            if (parts.isNotEmpty)
                              Divider(
                                height: 1.0,
                                thickness: 1.0,
                                indent: 16.0,
                                endIndent: 16.0,
                                color: AppColors.dividers,
                              ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16.0,
                                vertical: 14.0,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'متبقي $remainingStr $currencyLabel',
                                          style: TextStyle(
                                            fontFamily: AppTheme.fontFamily,
                                            fontSize: 15.0,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.text,
                                          ),
                                        ),
                                        if (receipt?.nextDueDate != null) ...[
                                          const SizedBox(height: 2.0),
                                          Text(
                                            'الميعاد ${_formatDate(receipt!.nextDueDate!, isArabic)}',
                                            style: TextStyle(
                                              fontFamily: AppTheme.fontFamily,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.secondaryText,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (canReceive) ...[
                                    const SizedBox(width: 10.0),
                                    OutlinedButton(
                                      onPressed: () =>
                                          _openReceiveSheet(context, upcomingItem),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.darkGreen,
                                        side: const BorderSide(
                                          color: AppColors.mainGreen,
                                          width: 1.2,
                                        ),
                                        minimumSize: const Size(44.0, 44.0),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16.0,
                                          vertical: 8.0,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12.0),
                                        ),
                                      ),
                                      child: Text(
                                        l10n?.expectedIncomeReceivedButton ??
                                            'استلمت',
                                        style: TextStyle(
                                          fontFamily: AppTheme.fontFamily,
                                          fontSize: 14.0,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.darkGreen,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12.0),

                    Text(
                      'كل جزء بتستلمه بيتسجّل دخل في تاريخه ومش بيتعدّل بعد كده.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
