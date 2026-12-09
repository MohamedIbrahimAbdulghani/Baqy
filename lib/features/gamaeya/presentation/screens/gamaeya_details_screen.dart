import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/arabic_date_helper.dart';
import '../../../../core/utils/cairo_time_helper.dart';
import '../../../../core/widgets/action_feedback_dialog.dart';
import '../../../../core/widgets/baqy_refresh.dart';
import '../../../../core/widgets/insufficient_balance_dialog.dart';
import '../../../../core/widgets/smooth_confirm_dialog.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../expenses/presentation/providers/expense_providers.dart';
import '../../domain/exceptions/gamaeya_exceptions.dart';
import '../../domain/models/gamaeya_item.dart';
import '../providers/gamaeya_providers.dart';
import '../utils/gamaeya_format_helper.dart';
import '../widgets/gamaeya_refund_sheet.dart';
import '../widgets/gamaeya_summary_card.dart';

class GamaeyaDetailsScreen extends ConsumerStatefulWidget {
  const GamaeyaDetailsScreen({
    super.key,
    required this.gamaeyaId,
  });

  final int gamaeyaId;

  @override
  ConsumerState<GamaeyaDetailsScreen> createState() =>
      _GamaeyaDetailsScreenState();
}

class _GamaeyaDetailsScreenState extends ConsumerState<GamaeyaDetailsScreen> {
  bool _isPaying = false;
  bool _isReceivingPayout = false;
  bool _isCancelling = false;

  void _invalidateHomeAndExpenses() {
    final now = DateTime.now();
    final currentYm = ArabicDateHelper.formatYearMonthKey(now.year, now.month);
    ref.invalidate(currentMonthRemainingProvider);
    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(yearsWithDataProvider);
    ref.invalidate(monthsWithDataProvider(now.year));
    ref.invalidate(monthCategoryTotalsProvider(currentYm));
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: AppTheme.fontFamily),
        ),
      ),
    );
  }

  Future<void> _confirmAndPayInstallment(
    BuildContext context,
    GamaeyaItem gamaeya,
    int monthNumber,
  ) async {
    if (_isPaying) return;
    setState(() => _isPaying = true);

    try {
      final l10n = AppLocalizations.of(context);
      final isArabic = Localizations.localeOf(context).languageCode == 'ar';
      final monthStr =
          GamaeyaFormatHelper.formatPlainInt(monthNumber, isArabic: isArabic);
      final amountStr = GamaeyaFormatHelper.formatAmount(
        gamaeya.monthlyAmount,
        isArabic: isArabic,
      );

      final amountInPiastres = (gamaeya.monthlyAmount * 100).round();
      final nowCairo =
          CairoTimeHelper.toCairo(ref.read(gamaeyaClockProvider)());
      final targetYm = ArabicDateHelper.formatYearMonthKey(
        nowCairo.year,
        nowCairo.month,
      );
      final monthRemaining =
          await ref.read(getMonthRemainingUseCaseProvider)(targetYm);
      if (!context.mounted) return;
      if (amountInPiastres > monthRemaining.remaining) {
        await InsufficientBalanceDialog.show(
          context: context,
          requestedPiastres: amountInPiastres,
          availablePiastres: monthRemaining.remaining,
          isGamaeya: true,
        );
        return;
      }

      final confirmed = await SmoothConfirmDialog.show(
        context: context,
        title: l10n?.gamaeyaPayConfirmTitle ?? 'تأكيد دفع القسط',
        message: l10n?.gamaeyaPayConfirmMessage(monthStr, amountStr) ??
            'تسجيل قسط شهر $monthStr بمبلغ $amountStr جنيه؟ مش هتقدر تعدّله أو تمسحه بعد كده.',
        confirmText: l10n?.confirm ?? 'تأكيد',
        cancelText: l10n?.cancel ?? 'إلغاء',
        isDestructive: false,
        icon: Icons.payments_outlined,
        iconColor: AppColors.mainGreen,
      );

      if (confirmed != true || !context.mounted) return;

      await ref.read(gamaeyaRepositoryProvider).payInstallment(
            gamaeyaId: gamaeya.id,
            monthNumber: monthNumber,
          );
      _invalidateHomeAndExpenses();

      if (!context.mounted) return;
      await ActionFeedbackDialog.show(
        context: context,
        type: ActionFeedbackType.paymentRecorded,
        title: l10n?.gamaeyaPaySuccessTitle ?? 'تم تسجيل القسط بنجاح',
        subtitle: l10n?.gamaeyaPaySuccessSubtitle(amountStr) ??
            'تم خصم $amountStr جنيه وتسجيله تحت تصنيف «جمعيات»',
      );
    } on DuplicateGamaeyaPaymentException catch (_) {
      if (!context.mounted) return;
      final l10n = AppLocalizations.of(context);
      _showSnackBar(
        context,
        l10n?.gamaeyaDuplicatePaymentMessage ?? 'تم دفع قسط هذا الشهر بالفعل',
      );
    } on GamaeyaCancelledException catch (e) {
      if (!context.mounted) return;
      _showSnackBar(context, e.message);
    } on GamaeyaInstallmentNotDueYetException catch (e) {
      if (!context.mounted) return;
      final l10n = AppLocalizations.of(context);
      final isArabic = Localizations.localeOf(context).languageCode == 'ar';
      final myText = GamaeyaFormatHelper.formatMonthYear(
        e.year,
        e.month,
        l10n,
        isArabic: isArabic,
      );
      _showSnackBar(
        context,
        l10n?.gamaeyaInstallmentNotDueYetError(myText) ??
            'لا يمكنك دفع قسط شهر $myText قبل ما يبدأ',
      );
    } finally {
      if (mounted) {
        setState(() => _isPaying = false);
      }
    }
  }

  Future<List<int>> _getDueUnpaidMonths(GamaeyaItem gamaeya) async {
    final nowCairo =
        CairoTimeHelper.toCairo(ref.read(gamaeyaClockProvider)());
    final payments = await ref
        .read(gamaeyaRepositoryProvider)
        .getPaymentsForGamaeya(gamaeya.id);
    final paidMonths = payments.map((p) => p.monthNumber).toSet();
    final dueUnpaid = <int>[];
    for (int m = 1; m <= gamaeya.totalMonths; m++) {
      if (!paidMonths.contains(m) &&
          gamaeya.isInstallmentDue(m, nowCairo: nowCairo)) {
        dueUnpaid.add(m);
      }
    }
    return dueUnpaid;
  }

  Future<bool?> _showPayDueInstallmentDialog(
    BuildContext context, {
    required int unpaidCount,
  }) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final countStr =
        GamaeyaFormatHelper.formatPlainInt(unpaidCount, isArabic: isArabic);
    final message = unpaidCount == 1
        ? 'لازم تدفع القسط الشهري الأول'
        : 'لسه عليك $countStr قسط، ادفعهم الأول';

    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20.0),
            ),
            title: Text(
              message,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 17.0,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(
                  'إلغاء',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    color: AppColors.secondaryText,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.mainGreen,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                ),
                child: const Text(
                  'دفعت القسط',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _receivePayout(
    BuildContext context,
    GamaeyaItem gamaeya,
  ) async {
    if (_isReceivingPayout) return;
    setState(() => _isReceivingPayout = true);

    try {
      var dueUnpaid = await _getDueUnpaidMonths(gamaeya);
      if (!context.mounted) return;
      if (dueUnpaid.isNotEmpty) {
        while (dueUnpaid.isNotEmpty) {
          if (!context.mounted) return;
          final payNow = await _showPayDueInstallmentDialog(
            context,
            unpaidCount: dueUnpaid.length,
          );
          if (payNow != true || !context.mounted) return;

          final amountInPiastres = (gamaeya.monthlyAmount * 100).round();
          final nowCairo =
              CairoTimeHelper.toCairo(ref.read(gamaeyaClockProvider)());
          final targetYm = ArabicDateHelper.formatYearMonthKey(
            nowCairo.year,
            nowCairo.month,
          );
          final monthRemaining =
              await ref.read(getMonthRemainingUseCaseProvider)(targetYm);
          if (!context.mounted) return;
          if (amountInPiastres > monthRemaining.remaining) {
            await InsufficientBalanceDialog.show(
              context: context,
              requestedPiastres: amountInPiastres,
              availablePiastres: monthRemaining.remaining,
              isGamaeya: true,
            );
            return;
          }

          await ref.read(gamaeyaRepositoryProvider).payInstallment(
                gamaeyaId: gamaeya.id,
                monthNumber: dueUnpaid.first,
              );
          _invalidateHomeAndExpenses();
          dueUnpaid = await _getDueUnpaidMonths(gamaeya);
        }
        return;
      }

      if (!context.mounted) return;
      final l10n = AppLocalizations.of(context);
      final isArabic = Localizations.localeOf(context).languageCode == 'ar';
      final payoutStr = GamaeyaFormatHelper.formatAmount(
        gamaeya.payoutAmount,
        isArabic: isArabic,
      );
      final payoutMy = gamaeya.payoutMonthYear;
      final monthText = GamaeyaFormatHelper.formatMonthYear(
        payoutMy.year,
        payoutMy.month,
        l10n,
        isArabic: isArabic,
      );

      final confirmed = await SmoothConfirmDialog.show(
        context: context,
        title: l10n?.gamaeyaPayoutConfirmTitle ?? 'تأكيد قبض الجمعية',
        message: l10n?.gamaeyaPayoutConfirmMessage(payoutStr, monthText) ??
            'تأكيد استلام قبض الجمعية بمبلغ $payoutStr جنيه عن شهر $monthText؟ هيتم إضافته لدخل الشهر ده ومش هتقدر تعدّله أو تمسحه.',
        confirmText: l10n?.gamaeyaPayoutConfirmButton ?? 'تأكيد القبض',
        cancelText: l10n?.gamaeyaPayoutNotYetButton ?? 'لسه',
        isDestructive: false,
        icon: Icons.payments_outlined,
        iconColor: AppColors.mainGreen,
      );

      if (confirmed != true || !context.mounted) return;

      await ref.read(gamaeyaRepositoryProvider).receivePayout(
            gamaeyaId: gamaeya.id,
          );
      _invalidateHomeAndExpenses();

      if (!context.mounted) return;
      await ActionFeedbackDialog.show(
        context: context,
        type: ActionFeedbackType.settled,
        title: l10n?.gamaeyaPayoutSuccessTitle ?? 'مبروك! تم تسجيل قبض الجمعية',
        subtitle: l10n?.gamaeyaPayoutSuccessSubtitle(payoutStr) ??
            'تم إضافة $payoutStr جنيه إلى رصيد الشهر',
      );
    } on GamaeyaUnpaidInstallmentsBeforePayoutException catch (e) {
      if (!context.mounted) return;
      _showSnackBar(context, e.message);
    } on GamaeyaPayoutAlreadyReceivedException catch (_) {
      if (!context.mounted) return;
      final l10n = AppLocalizations.of(context);
      _showSnackBar(
        context,
        l10n?.gamaeyaPayoutAlreadyReceivedMessage ??
            'تم تسجيل قبض هذه الجمعية بالفعل',
      );
    } on GamaeyaCancelledException catch (e) {
      if (!context.mounted) return;
      _showSnackBar(context, e.message);
    } on GamaeyaPayoutNotDueYetException catch (e) {
      if (!context.mounted) return;
      final l10n = AppLocalizations.of(context);
      final isArabic = Localizations.localeOf(context).languageCode == 'ar';
      final myText = GamaeyaFormatHelper.formatMonthYear(
        e.year,
        e.month,
        l10n,
        isArabic: isArabic,
      );
      _showSnackBar(
        context,
        l10n?.gamaeyaPayoutNotDueYetError(myText) ??
            'ميعاد قبض الجمعية لسه مجاش، هيتفعل في شهر $myText',
      );
    } finally {
      if (mounted) {
        setState(() => _isReceivingPayout = false);
      }
    }
  }

  Future<void> _confirmAndCancel(
    BuildContext context,
    GamaeyaItem gamaeya,
  ) async {
    if (_isCancelling || !gamaeya.canCancel) return;
    setState(() => _isCancelling = true);

    try {
      final l10n = AppLocalizations.of(context);

      final confirmed = await SmoothConfirmDialog.show(
        context: context,
        title: l10n?.gamaeyaCancelConfirmTitle ?? 'إلغاء الجمعية؟',
        message: l10n?.gamaeyaCancelConfirmMessage ??
            'لو ألغيت الجمعية، الأقساط الجاية هتتوقف، وكل اللي اتدفع أو اتقبض بالفعل هيفضل زي ما هو. الإلغاء نهائي ومش هتقدر ترجّعها تاني.',
        confirmText: l10n?.gamaeyaCancelConfirmAction ?? 'تأكيد الإلغاء',
        cancelText: l10n?.gamaeyaCancelBackAction ?? 'تراجع',
        isDestructive: true,
        icon: Icons.cancel_outlined,
      );

      if (confirmed != true || !context.mounted) return;

      int? refundAmountInPiastres;
      DateTime? refundedAt;
      if (gamaeya.paidCount > 0 && !gamaeya.hasReceivedPayout) {
        final nowCairo =
            CairoTimeHelper.toCairo(ref.read(gamaeyaClockProvider)());
        final decision = await GamaeyaRefundDialogs.showCancelRefundDialog(
          context: context,
          gamaeya: gamaeya,
          nowCairo: nowCairo,
        );
        if (decision == null || !context.mounted) return;
        if (decision.choice == GamaeyaCancelRefundChoice.full) {
          refundAmountInPiastres = gamaeya.totalPaidPiastres;
          refundedAt = decision.refundedAt;
        } else if (decision.choice == GamaeyaCancelRefundChoice.partial) {
          refundAmountInPiastres = decision.partialAmountInPiastres;
          refundedAt = decision.refundedAt;
        }
      }

      final name = gamaeya.name;
      final wasDeleted =
          await ref.read(gamaeyaRepositoryProvider).cancelGamaeya(
                gamaeya.id,
                refundAmountInPiastres: refundAmountInPiastres,
                refundedAt: refundedAt,
              );
      if (refundAmountInPiastres != null) {
        _invalidateHomeAndExpenses();
      }

      if (!context.mounted) return;
      if (wasDeleted) {
        final router = GoRouter.maybeOf(context);
        if (router != null && router.canPop()) {
          router.pop();
        } else if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      }

      final targetContext =
          rootNavigatorKey.currentContext ?? (context.mounted ? context : null);
      if (targetContext != null && targetContext.mounted) {
        await ActionFeedbackDialog.show(
          context: targetContext,
          type: ActionFeedbackType.deleted,
          title: wasDeleted
              ? (l10n?.gamaeyaDeletedSuccessTitle ?? 'تم حذف الجمعية')
              : (l10n?.gamaeyaCancelledSuccessTitle ?? 'تم إلغاء الجمعية'),
          subtitle: wasDeleted
              ? (l10n?.gamaeyaDeletedSuccessSubtitle(name) ??
                  'تم حذف $name بنجاح')
              : (l10n?.gamaeyaCancelledSuccessSubtitle(name) ??
                  'تم إلغاء $name مع الحفاظ على كل المعاملات المسجلة'),
        );
      }
    } on GamaeyaCannotCancelAfterPayoutException catch (e) {
      if (!context.mounted) return;
      final l10n = AppLocalizations.of(context);
      _showSnackBar(
        context,
        l10n?.gamaeyaCannotCancelAfterPayoutError ?? e.message,
      );
    } finally {
      if (mounted) {
        setState(() => _isCancelling = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final gamaeyaAsync =
        ref.watch(gamaeyaDetailsStreamProvider(widget.gamaeyaId));
    final paymentsAsync =
        ref.watch(gamaeyaPaymentsStreamProvider(widget.gamaeyaId));
    final nowCairo = CairoTimeHelper.toCairo(ref.watch(gamaeyaClockProvider)());

    return gamaeyaAsync.when(
      data: (gamaeya) {
        if (gamaeya == null) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
            body: const SizedBox.shrink(),
          );
        }

        final payments = paymentsAsync.value ?? const [];
        final paidMonths = payments.map((p) => p.monthNumber).toSet();

        int? nextUnpaidMonth;
        for (int m = 1; m <= gamaeya.totalMonths; m++) {
          if (!paidMonths.contains(m)) {
            nextUnpaidMonth = m;
            break;
          }
        }

        final payoutMy = gamaeya.payoutMonthYear;
        final payoutMonthYearText = GamaeyaFormatHelper.formatMonthYear(
          payoutMy.year,
          payoutMy.month,
          l10n,
          isArabic: isArabic,
        );
        final canReceivePayout =
            !gamaeya.isCancelled && gamaeya.isPayoutDue(nowCairo: nowCairo);

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: false,
            title: Text(
              gamaeya.name,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 22.0,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
            leading: IconButton(
              icon: Icon(
                isArabic
                    ? Icons.arrow_forward_ios_rounded
                    : Icons.arrow_back_ios_rounded,
                size: 20.0,
                color: AppColors.text,
              ),
              onPressed: () => context.pop(),
            ),
            actions: [
              if (!gamaeya.isCancelled && !gamaeya.isCompleted)
                IconButton(
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 22.0,
                    color: AppColors.text,
                  ),
                  tooltip: l10n?.gamaeyaEditTooltip ?? 'تعديل الجمعية',
                  onPressed: () => context.push('/add-gamaeya', extra: gamaeya),
                ),
            ],
          ),
          body: SafeArea(
            child: BaqyRefresh(
              onRefresh: () async {
                ref.invalidate(databaseChangesProvider);
                ref.invalidate(gamaeyaDetailsStreamProvider(widget.gamaeyaId));
                ref.invalidate(gamaeyaPaymentsStreamProvider(widget.gamaeyaId));
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 12.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GamaeyaSummaryCard(
                      gamaeya: gamaeya,
                      showPayoutAmount: true,
                      onRecordRefund: gamaeya.hasRefundableRemaining
                          ? () => GamaeyaRefundDialogs.recordLaterRefund(
                                context: context,
                                ref: ref,
                                gamaeya: gamaeya,
                              )
                          : null,
                    ),

                    const SizedBox(height: 22.0),
                    Text(
                      l10n?.gamaeyaMonthsSectionTitle ?? 'الأقساط الشهرية',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 18.0,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 12.0),

                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: gamaeya.totalMonths,
                      separatorBuilder: (_, _) => const SizedBox(height: 10.0),
                      itemBuilder: (context, index) {
                        final monthNumber = index + 1;
                        final isPaid = paidMonths.contains(monthNumber);
                        final isPayoutMonth =
                            monthNumber == gamaeya.payoutTurn;
                        final isNextUnpaid = monthNumber == nextUnpaidMonth;

                        final my = gamaeya.monthYearForTurn(monthNumber);
                        final monthYearText =
                            GamaeyaFormatHelper.formatMonthYear(
                          my.year,
                          my.month,
                          l10n,
                          isArabic: isArabic,
                        );
                        final monthNumStr = GamaeyaFormatHelper.formatPlainInt(
                          monthNumber,
                          isArabic: isArabic,
                        );

                        final isMonthDue = gamaeya.isInstallmentDue(
                          monthNumber,
                          nowCairo: nowCairo,
                        );
                        final showInstallmentAction =
                            !gamaeya.isCancelled && isNextUnpaid;
                        final canPayInstallment =
                            showInstallmentAction && isMonthDue;

                        final String? payDisabledReason;
                        if (showInstallmentAction && !canPayInstallment) {
                          payDisabledReason =
                              l10n?.gamaeyaInstallmentStartsInMonth(
                                    monthYearText,
                                  ) ??
                                  'يتفعل في شهر $monthYearText';
                        } else {
                          payDisabledReason = null;
                        }

                        final showPayoutAction = !gamaeya.isCancelled &&
                            isPayoutMonth &&
                            !gamaeya.hasReceivedPayout;

                        return Container(
                          padding: const EdgeInsets.all(14.0),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(14.0),
                            border: Border.all(
                              color: isPayoutMonth
                                  ? AppColors.mainGreen.withValues(alpha: 0.45)
                                  : AppColors.inputBorder
                                      .withValues(alpha: 0.5),
                              width: isPayoutMonth ? 1.4 : 1.0,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      l10n?.gamaeyaMonthTurnLabel(
                                            monthNumStr,
                                            monthYearText,
                                          ) ??
                                          'شهر $monthNumStr · $monthYearText',
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 15.0,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.text,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8.0),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10.0,
                                      vertical: 4.0,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isPaid
                                          ? AppColors.mainGreen
                                              .withValues(alpha: 0.14)
                                          : AppColors.subtleButton,
                                      borderRadius: BorderRadius.circular(20.0),
                                    ),
                                    child: Text(
                                      isPaid
                                          ? (l10n?.gamaeyaStatusPaid ?? 'مدفوع')
                                          : (l10n?.gamaeyaStatusUnpaid ??
                                              'غير مدفوع'),
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 12.0,
                                        fontWeight: FontWeight.bold,
                                        color: isPaid
                                            ? AppColors.mainGreen
                                            : AppColors.secondaryText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (isPayoutMonth) ...[
                                const SizedBox(height: 8.0),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8.0,
                                        vertical: 3.0,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.coinGold
                                            .withValues(alpha: 0.2),
                                        borderRadius:
                                            BorderRadius.circular(8.0),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.star_rounded,
                                            size: 15.0,
                                            color: AppColors.coinBronze,
                                          ),
                                          const SizedBox(width: 4.0),
                                          Text(
                                            l10n?.gamaeyaPayoutMarker ??
                                                'شهر القبض',
                                            style: const TextStyle(
                                              fontFamily: AppTheme.fontFamily,
                                              fontSize: 12.0,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.coinBronze,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (gamaeya.hasReceivedPayout) ...[
                                      const SizedBox(width: 8.0),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8.0,
                                          vertical: 3.0,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.mainGreen
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(8.0),
                                        ),
                                        child: Text(
                                          l10n?.gamaeyaPayoutReceivedBadge ??
                                              'تم القبض',
                                          style: const TextStyle(
                                            fontFamily: AppTheme.fontFamily,
                                            fontSize: 12.0,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.mainGreen,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                              if (showInstallmentAction || showPayoutAction) ...[
                                const SizedBox(height: 12.0),
                                Row(
                                  children: [
                                    if (showInstallmentAction)
                                      Expanded(
                                        child: SizedBox(
                                          height: 42.0,
                                          child: ElevatedButton(
                                            onPressed:
                                                (canPayInstallment && !_isPaying)
                                                    ? () =>
                                                        _confirmAndPayInstallment(
                                                          context,
                                                          gamaeya,
                                                          monthNumber,
                                                        )
                                                    : null,
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  const Color(0xFF4A7C59),
                                              foregroundColor: Colors.white,
                                              disabledBackgroundColor:
                                                  AppColors.subtleButton,
                                              disabledForegroundColor:
                                                  AppColors.secondaryText,
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12.0),
                                              ),
                                            ),
                                            child: Text(
                                              l10n?.gamaeyaPayInstallmentButton ??
                                                  'دفعت القسط',
                                              style: const TextStyle(
                                                fontFamily: AppTheme.fontFamily,
                                                fontSize: 14.0,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    if (showInstallmentAction &&
                                        showPayoutAction)
                                      const SizedBox(width: 10.0),
                                    if (showPayoutAction)
                                      Expanded(
                                        child: SizedBox(
                                          height: 42.0,
                                          child: OutlinedButton(
                                            onPressed: (canReceivePayout &&
                                                    !_isReceivingPayout)
                                                ? () => _receivePayout(
                                                      context,
                                                      gamaeya,
                                                    )
                                                : null,
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  AppColors.mainGreen,
                                              disabledForegroundColor:
                                                  AppColors.secondaryText,
                                              side: BorderSide(
                                                color: canReceivePayout
                                                    ? AppColors.mainGreen
                                                    : AppColors.dividers,
                                                width: 1.3,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12.0),
                                              ),
                                            ),
                                            child: Text(
                                              l10n?.gamaeyaReceivePayoutButton ??
                                                  'قبضت الجمعية',
                                              style: const TextStyle(
                                                fontFamily: AppTheme.fontFamily,
                                                fontSize: 14.0,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                if (payDisabledReason != null) ...[
                                  const SizedBox(height: 8.0),
                                  Text(
                                    payDisabledReason,
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 12.0,
                                      color: AppColors.secondaryText,
                                    ),
                                  ),
                                ],
                                if (showPayoutAction && !canReceivePayout) ...[
                                  const SizedBox(height: 8.0),
                                  Text(
                                    l10n?.gamaeyaPayoutStartsInMonth(
                                          payoutMonthYearText,
                                        ) ??
                                        'يتفعل في شهر $payoutMonthYearText',
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 12.0,
                                      color: AppColors.secondaryText,
                                    ),
                                  ),
                                ],
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                    if (!gamaeya.isCancelled && !gamaeya.isFullySettled) ...[
                      const SizedBox(height: 24.0),
                      SizedBox(
                        height: 48.0,
                        child: ElevatedButton.icon(
                          onPressed: (_isCancelling || !gamaeya.canCancel)
                              ? null
                              : () => _confirmAndCancel(context, gamaeya),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.errorRed,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: AppColors.subtleButton,
                            disabledForegroundColor: AppColors.secondaryText,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.0),
                            ),
                          ),
                          icon: const Icon(Icons.cancel_outlined, size: 20.0),
                          label: Text(
                            l10n?.gamaeyaCancelButton ?? 'إلغاء الجمعية',
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 15.0,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24.0),
                  ],
                ),
              ),
            ),
          ),
        );
      },
      loading: () => Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.mainGreen),
        ),
      ),
      error: (_, _) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: const SizedBox.shrink(),
      ),
    );
  }
}
