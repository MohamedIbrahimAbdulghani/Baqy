import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../core/widgets/action_feedback_dialog.dart';
import '../../../../core/widgets/baqy_refresh.dart';
import '../../../../core/widgets/empty_state_welcome_card.dart';
import '../../../../core/widgets/smooth_confirm_dialog.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../backup/presentation/providers/backup_providers.dart';
import '../../domain/models/expected_income_upcoming_item.dart';
import '../../domain/utils/expected_income_calculator.dart';
import '../providers/expected_income_providers.dart';
import '../screens/expected_income_parts_screen.dart';
import 'expected_income_received_section.dart';
import 'expected_income_upcoming_card.dart';
import 'expected_income_year_summary_card.dart';
import 'receive_expected_income_sheet.dart';

/// Main view for the "دخل متوقع" (Expected Income) sub-tab inside المواعيد.
class ExpectedIncomeView extends ConsumerWidget {
  const ExpectedIncomeView({super.key});

  Future<void> _handleReceive(
    BuildContext context,
    WidgetRef ref,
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

  Future<void> _handleSkip(
    BuildContext context,
    WidgetRef ref,
    ExpectedIncomeUpcomingItem item,
  ) async {
    await ref.read(expectedIncomeRepositoryProvider).skipOccurrence(
          planId: item.plan.id,
          dueDate: item.dueDate,
        );
    try {
      ref.read(backupSyncControllerProvider)?.flush();
    } catch (_) {}

    final targetContext =
        rootNavigatorKey.currentContext ?? (context.mounted ? context : null);
    if (targetContext != null && targetContext.mounted) {
      await ActionFeedbackDialog.show(
        context: targetContext,
        type: ActionFeedbackType.updated,
        title: 'تم تخطّي الميعاد ده',
        subtitle:
            'تم تخطّي ميعاد المرة دي لـ «${item.plan.name}» بدون إضافة دخل، وهيكمّل في الميعاد اللي بعده.',
      );
    }
  }

  Future<void> _handleDelete(
    BuildContext context,
    WidgetRef ref,
    ExpectedIncomeUpcomingItem item,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await SmoothConfirmDialog.show(
      context: context,
      title: l10n?.expectedIncomeDeleteTitle ?? 'حذف الدخل المتوقع؟',
      message: l10n?.expectedIncomeDeleteMessage ??
          'هيتشال من المواعيد الجاية بس، وأي دخل اتسجّل قبل كده هيفضل زي ما هو.',
      confirmText: l10n?.delete ?? 'حذف',
      cancelText: l10n?.cancel ?? 'إلغاء',
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );

    if (confirmed == true) {
      try {
        await ref.read(expectedIncomeRepositoryProvider).softDeletePlan(item.plan.id);
        try {
          ref.read(backupSyncControllerProvider)?.flush();
        } catch (_) {}

        final targetContext =
            rootNavigatorKey.currentContext ?? (context.mounted ? context : null);
        if (targetContext != null && targetContext.mounted) {
          await ActionFeedbackDialog.show(
            context: targetContext,
            type: ActionFeedbackType.deleted,
            title: 'تم حذف الدخل المتوقع',
            subtitle:
                'تم حذف «${item.plan.name}» من المواعيد الجاية، وأي دخل اتسجّل قبل كده هيفضل زي ما هو.',
          );
        }
      } on ArgumentError catch (e) {
        final targetContext =
            rootNavigatorKey.currentContext ?? (context.mounted ? context : null);
        if (targetContext != null && targetContext.mounted) {
          await ActionFeedbackDialog.show(
            context: targetContext,
            type: ActionFeedbackType.updated,
            title: 'مينفعش يتحذف',
            subtitle: e.message?.toString() ?? 'استلمت جزء من الدخل ده.',
          );
        }
      }
    }
  }

  Future<void> _handleClosePartial(
    BuildContext context,
    WidgetRef ref,
    ExpectedIncomeUpcomingItem item,
  ) async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final receivedStr = NumberFormatter.formatCurrency(
      item.receivedEgp,
      isArabic: isArabic,
    );

    final confirmed = await SmoothConfirmDialog.show(
      context: context,
      title: 'مش هستلم الباقي؟',
      message: 'هيتقفل على اللي استلمته ($receivedStr جنيه) ومينفعش يتغيّر',
      confirmText: 'قفل الدفعة',
      cancelText: 'إلغاء',
      isDestructive: false,
      icon: Icons.lock_outline_rounded,
    );

    if (confirmed == true) {
      await ref.read(expectedIncomeRepositoryProvider).closePartialOccurrence(
            planId: item.plan.id,
            dueDate: item.dueDate,
          );
      try {
        ref.read(backupSyncControllerProvider)?.flush();
      } catch (_) {}

      final targetContext =
          rootNavigatorKey.currentContext ?? (context.mounted ? context : null);
      if (targetContext != null && targetContext.mounted) {
        await ActionFeedbackDialog.show(
          context: targetContext,
          type: ActionFeedbackType.updated,
          title: 'تم قفل الدفعة',
          subtitle: 'اتقفلت دفعة «${item.plan.name}» على $receivedStr جنيه.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(expectedIncomeClockProvider)();
    final currentCairoYear = ExpectedIncomeCalculator.nowInCairo(now).year;
    final selectedYear = ref.watch(expectedIncomeSelectedYearProvider);
    final availableYears = ref.watch(expectedIncomeAvailableYearsProvider);
    final isPastYear = selectedYear < currentCairoYear;

    final plansAsync = ref.watch(expectedIncomePlansStreamProvider);
    final summaryAsync = ref.watch(expectedIncomeYearSummaryProvider(selectedYear));
    final upcomingAsync = ref.watch(expectedIncomeUpcomingProvider);
    final entriesAsync = ref.watch(expectedIncomeReceiptEntriesStreamProvider);

    final allPlans = plansAsync.value ?? const [];
    final activePlans = allPlans.where((p) => !p.isDeleted).toList();
    final upcomingItems = upcomingAsync.value ?? const [];
    final allEntries = entriesAsync.value ?? const [];

    final yearEntries = ExpectedIncomeCalculator.entriesForYear(
      year: selectedYear,
      entries: allEntries,
    );
    final visibleEntries = isPastYear
        ? yearEntries
        : yearEntries
            .where((e) => e.receipt.isReceived || e.receipt.isClosed)
            .toList();

    final currentIdx = availableYears.indexOf(selectedYear);
    final canGoBack = currentIdx > 0;
    final canGoForward = selectedYear < currentCairoYear &&
        currentIdx >= 0 &&
        currentIdx < availableYears.length - 1;

    final showEmptyCurrentYear = !isPastYear &&
        activePlans.isEmpty &&
        upcomingItems.isEmpty &&
        visibleEntries.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: BaqyRefresh(
            onRefresh: () async {
              ref.invalidate(expectedIncomePlansStreamProvider);
              ref.invalidate(expectedIncomeReceiptsStreamProvider);
              ref.invalidate(expectedIncomeReceiptEntriesStreamProvider);
            },
            child: showEmptyCurrentYear
                ? LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        20.0,
                        12.0,
                        20.0,
                        AppDimensions.tabContentBottomPadding,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight -
                                  12.0 -
                                  AppDimensions.tabContentBottomPadding)
                              .clamp(0.0, double.infinity),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (availableYears.length > 1 &&
                                summaryAsync.hasValue) ...[
                              ExpectedIncomeYearSummaryCard(
                                summary: summaryAsync.value!,
                                canGoBack: canGoBack,
                                canGoForward: canGoForward,
                                onPreviousYear: canGoBack
                                    ? () => ref
                                        .read(expectedIncomeSelectedYearProvider.notifier)
                                        .selectYear(availableYears[currentIdx - 1])
                                    : null,
                                onNextYear: canGoForward
                                    ? () => ref
                                        .read(expectedIncomeSelectedYearProvider.notifier)
                                        .selectYear(availableYears[currentIdx + 1])
                                    : null,
                              ),
                              const SizedBox(height: 18.0),
                            ],
                            EmptyStateWelcomeCard(
                              icon: Icons.account_balance_wallet_outlined,
                              title: l10n?.expectedIncomeEmptyTitle ??
                                  'خطّط لدخلك المتوقع',
                              subtitle: l10n?.expectedIncomeEmptySubtitle ??
                                  'سجّل الإيجارات أو الدفعات اللي جايالك عشان تتابعها في السنة كلها، ومن غير ما تغيّر المتبقي غير لما تستلمها.',
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      20.0,
                      4.0,
                      20.0,
                      AppDimensions.tabContentBottomPadding,
                    ),
                    children: [
                      if (summaryAsync.hasValue)
                        ExpectedIncomeYearSummaryCard(
                          summary: summaryAsync.value!,
                          canGoBack: canGoBack,
                          canGoForward: canGoForward,
                          onPreviousYear: canGoBack
                              ? () => ref
                                  .read(expectedIncomeSelectedYearProvider.notifier)
                                  .selectYear(availableYears[currentIdx - 1])
                              : null,
                          onNextYear: canGoForward
                              ? () => ref
                                  .read(expectedIncomeSelectedYearProvider.notifier)
                                  .selectYear(availableYears[currentIdx + 1])
                              : null,
                        ),
                      const SizedBox(height: 10.0),
                      if (!isPastYear) ...[
                        Text(
                          l10n?.expectedIncomePlanningNote ??
                              'للتخطيط بس. المتبقي مش بيتغيّر غير لما تدوس «استلمت».',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 18.0),
                      ] else
                        const SizedBox(height: 8.0),
                      if (!isPastYear && upcomingItems.isNotEmpty) ...[
                        Text(
                          l10n?.expectedIncomeComingSoon ?? 'الجاي قريب',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 18.0,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 12.0),
                        ExpectedIncomeUpcomingCard(
                          items: upcomingItems,
                          onReceiveTap: (item) =>
                              _handleReceive(context, ref, item),
                          onEditTap: (item) {
                            context.push('/add-expected-income', extra: item.plan);
                          },
                          onSkipTap: (item) => _handleSkip(context, ref, item),
                          onClosePartialTap: (item) =>
                              _handleClosePartial(context, ref, item),
                          onDeleteTap: (item) =>
                              _handleDelete(context, ref, item),
                          onCardTap: (item) {
                            final args = ExpectedIncomePartsArgs(
                              planId: item.plan.id,
                              dueDate: item.dueDate,
                            );
                            final router = GoRouter.maybeOf(context);
                            if (router != null) {
                              router.push('/expected-income-parts', extra: args);
                            } else {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      ExpectedIncomePartsScreen(args: args),
                                ),
                              );
                            }
                          },
                        ),
                        if (upcomingItems.any((i) => i.hasPartialReceipts)) ...[
                          const SizedBox(height: 10.0),
                          Text(
                            'دوس على كارت الدخل تشوف الأجزاء اللي استلمتها.',
                            textAlign: TextAlign.start,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ],
                      if (visibleEntries.isNotEmpty) ...[
                        if (!isPastYear && upcomingItems.isNotEmpty)
                          const SizedBox(height: 18.0),
                        ExpectedIncomeReceivedSection(
                          entries: visibleEntries,
                          isArchiveMode: isPastYear,
                          onEntryTap: (entry) {
                            final args = ExpectedIncomePartsArgs(
                              planId: entry.receipt.planId,
                              dueDate: entry.receipt.dueDate,
                            );
                            final router = GoRouter.maybeOf(context);
                            if (router != null) {
                              router.push('/expected-income-parts', extra: args);
                            } else {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      ExpectedIncomePartsScreen(args: args),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
