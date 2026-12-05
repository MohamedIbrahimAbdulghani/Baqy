import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/arabic_date_helper.dart';
import '../../../../core/utils/cairo_time_helper.dart';
import '../../../../core/widgets/action_feedback_dialog.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../expenses/presentation/providers/expense_providers.dart';
import '../../domain/exceptions/gamaeya_exceptions.dart';
import '../../domain/models/gamaeya_item.dart';
import '../providers/gamaeya_providers.dart';
import '../utils/gamaeya_format_helper.dart';

enum GamaeyaCancelRefundChoice {
  full,
  partial,
  none,
}

class GamaeyaCancelRefundDecision {
  const GamaeyaCancelRefundDecision({
    required this.choice,
    required this.refundedAt,
    this.partialAmountInPiastres,
  });

  final GamaeyaCancelRefundChoice choice;
  final DateTime refundedAt;
  final int? partialAmountInPiastres;
}

class GamaeyaRefundFormResult {
  const GamaeyaRefundFormResult({
    required this.amountInPiastres,
    required this.refundedAt,
  });

  final int amountInPiastres;
  final DateTime refundedAt;
}

abstract final class GamaeyaRefundDialogs {
  static Future<GamaeyaCancelRefundDecision?> showCancelRefundDialog({
    required BuildContext context,
    required GamaeyaItem gamaeya,
    required DateTime nowCairo,
  }) async {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final totalPaidStr = GamaeyaFormatHelper.formatAmount(
      gamaeya.totalPaidAmount,
      isArabic: isArabic,
    );

    final todayDate = DateTime(nowCairo.year, nowCairo.month, nowCairo.day);
    DateTime selectedDate = todayDate;

    final choice = await showDialog<({GamaeyaCancelRefundChoice choice, DateTime date})>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final dateText = GamaeyaFormatHelper.formatFullDate(
              selectedDate,
              l10n,
              isArabic: isArabic,
            );
            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                backgroundColor: AppColors.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20.0),
                ),
                title: Text(
                  'المنظّم رجّع فلوسك؟',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 18.0,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020, 1, 1),
                          lastDate: todayDate,
                        );
                        if (picked != null) {
                          setDialogState(() {
                            selectedDate = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                            );
                          });
                        }
                      },
                      borderRadius: BorderRadius.circular(10.0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12.0,
                          vertical: 10.0,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(10.0),
                          border: Border.all(
                            color: AppColors.inputBorder.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_rounded,
                              size: 16.0,
                              color: AppColors.mainGreen,
                            ),
                            const SizedBox(width: 8.0),
                            Expanded(
                              child: Text(
                                'تاريخ الاسترجاع: $dateText',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 13.0,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14.0),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(dialogContext).pop((
                          choice: GamaeyaCancelRefundChoice.full,
                          date: selectedDate,
                        ));
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.mainGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                      child: Text(
                        'رجّع كله ($totalPaidStr جنيه)',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 14.0,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8.0),
                    OutlinedButton(
                      onPressed: () {
                        Navigator.of(dialogContext).pop((
                          choice: GamaeyaCancelRefundChoice.partial,
                          date: selectedDate,
                        ));
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.mainGreen,
                        side: const BorderSide(color: AppColors.mainGreen),
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                      child: const Text(
                        'رجّع جزء',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 14.0,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8.0),
                    TextButton(
                      onPressed: () {
                        Navigator.of(dialogContext).pop((
                          choice: GamaeyaCancelRefundChoice.none,
                          date: selectedDate,
                        ));
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.secondaryText,
                        padding: const EdgeInsets.symmetric(vertical: 10.0),
                      ),
                      child: const Text(
                        'لسه ما رجّعش',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 14.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (choice == null || !context.mounted) return null;

    if (choice.choice == GamaeyaCancelRefundChoice.full) {
      return GamaeyaCancelRefundDecision(
        choice: GamaeyaCancelRefundChoice.full,
        refundedAt: _toUtcForPickedDay(choice.date, nowCairo),
      );
    }

    if (choice.choice == GamaeyaCancelRefundChoice.none) {
      return GamaeyaCancelRefundDecision(
        choice: GamaeyaCancelRefundChoice.none,
        refundedAt: _toUtcForPickedDay(choice.date, nowCairo),
      );
    }

    // Partial refund: open amount + date sheet
    final partial = await showAmountDateSheet(
      context: context,
      maxAmountPiastres: gamaeya.totalPaidPiastres,
      initialAmountEgp: null,
      initialDate: choice.date,
      nowCairo: nowCairo,
      title: 'مبلغ الاسترجاع',
    );
    if (partial == null) return null;

    return GamaeyaCancelRefundDecision(
      choice: GamaeyaCancelRefundChoice.partial,
      refundedAt: partial.refundedAt,
      partialAmountInPiastres: partial.amountInPiastres,
    );
  }

  static Future<GamaeyaRefundFormResult?> showAmountDateSheet({
    required BuildContext context,
    required int maxAmountPiastres,
    double? initialAmountEgp,
    DateTime? initialDate,
    required DateTime nowCairo,
    String title = 'صاحب الجمعية رجّع فلوسي',
  }) {
    final todayDate = DateTime(nowCairo.year, nowCairo.month, nowCairo.day);
    final initDate = initialDate ?? todayDate;
    return showModalBottomSheet<GamaeyaRefundFormResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GamaeyaRefundAmountDateSheet(
        title: title,
        maxAmountPiastres: maxAmountPiastres,
        initialAmountEgp: initialAmountEgp,
        initialDate: initDate,
        todayDate: todayDate,
        nowCairo: nowCairo,
      ),
    );
  }

  static Future<void> recordLaterRefund({
    required BuildContext context,
    required WidgetRef ref,
    required GamaeyaItem gamaeya,
  }) async {
    if (!gamaeya.hasRefundableRemaining) return;
    final nowCairo = CairoTimeHelper.toCairo(ref.read(gamaeyaClockProvider)());
    final form = await showAmountDateSheet(
      context: context,
      maxAmountPiastres: gamaeya.refundableRemainingPiastres,
      initialAmountEgp: gamaeya.refundableRemaining,
      nowCairo: nowCairo,
    );
    if (form == null || !context.mounted) return;

    try {
      await ref.read(gamaeyaRepositoryProvider).recordGamaeyaRefund(
            gamaeyaId: gamaeya.id,
            amountInPiastres: form.amountInPiastres,
            refundedAt: form.refundedAt,
          );

      final currentYm = ArabicDateHelper.formatYearMonthKey(
        nowCairo.year,
        nowCairo.month,
      );
      final refundYm = ArabicDateHelper.formatYearMonthKey(
        CairoTimeHelper.toCairo(form.refundedAt).year,
        CairoTimeHelper.toCairo(form.refundedAt).month,
      );
      ref.invalidate(currentMonthRemainingProvider);
      ref.invalidate(recentTransactionsProvider);
      ref.invalidate(yearsWithDataProvider);
      ref.invalidate(monthsWithDataProvider(nowCairo.year));
      ref.invalidate(monthCategoryTotalsProvider(currentYm));
      if (refundYm != currentYm) {
        ref.invalidate(monthCategoryTotalsProvider(refundYm));
      }

      if (!context.mounted) return;
      final isArabic = Localizations.localeOf(context).languageCode == 'ar';
      final amountStr = GamaeyaFormatHelper.formatAmount(
        form.amountInPiastres / 100.0,
        isArabic: isArabic,
      );
      await ActionFeedbackDialog.show(
        context: context,
        type: ActionFeedbackType.settled,
        title: 'تم تسجيل الاسترجاع',
        subtitle: 'تم إضافة $amountStr جنيه إلى رصيد الشهر',
      );
    } on GamaeyaRefundExceedsPaidException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.message,
            style: const TextStyle(fontFamily: AppTheme.fontFamily),
          ),
        ),
      );
    } on GamaeyaRefundNotAllowedException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.message,
            style: const TextStyle(fontFamily: AppTheme.fontFamily),
          ),
        ),
      );
    }
  }

  static DateTime _toUtcForPickedDay(DateTime pickedDay, DateTime nowCairo) {
    final isToday = pickedDay.year == nowCairo.year &&
        pickedDay.month == nowCairo.month &&
        pickedDay.day == nowCairo.day;
    if (isToday) {
      return nowCairo.toUtc();
    }
    return tz.TZDateTime(
      CairoTimeHelper.cairoLocation,
      pickedDay.year,
      pickedDay.month,
      pickedDay.day,
      12,
      0,
    ).toUtc();
  }
}

class _GamaeyaRefundAmountDateSheet extends StatefulWidget {
  const _GamaeyaRefundAmountDateSheet({
    required this.title,
    required this.maxAmountPiastres,
    required this.initialAmountEgp,
    required this.initialDate,
    required this.todayDate,
    required this.nowCairo,
  });

  final String title;
  final int maxAmountPiastres;
  final double? initialAmountEgp;
  final DateTime initialDate;
  final DateTime todayDate;
  final DateTime nowCairo;

  @override
  State<_GamaeyaRefundAmountDateSheet> createState() =>
      _GamaeyaRefundAmountDateSheetState();
}

class _GamaeyaRefundAmountDateSheetState
    extends State<_GamaeyaRefundAmountDateSheet> {
  late final TextEditingController _amountController;
  late DateTime _selectedDate;
  String? _errorText;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.initialAmountEgp != null
          ? GamaeyaFormatHelper.formatInputAmount(widget.initialAmountEgp!)
          : '',
    );
    _selectedDate = widget.initialDate;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_isSubmitting) return;
    final parsed = GamaeyaFormatHelper.parsePositiveDouble(_amountController.text);
    if (parsed == null) {
      setState(() => _errorText = 'أدخل مبلغ أكبر من الصفر');
      return;
    }
    final piastres = (parsed * 100).round();
    if (piastres <= 0) {
      setState(() => _errorText = 'أدخل مبلغ أكبر من الصفر');
      return;
    }
    if (piastres > widget.maxAmountPiastres) {
      final isArabic = Localizations.localeOf(context).languageCode == 'ar';
      final maxStr = GamaeyaFormatHelper.formatAmount(
        widget.maxAmountPiastres / 100.0,
        isArabic: isArabic,
      );
      setState(() => _errorText = 'المبلغ مينفعش يزيد عن $maxStr جنيه');
      return;
    }
    setState(() => _isSubmitting = true);
    Navigator.of(context).pop(
      GamaeyaRefundFormResult(
        amountInPiastres: piastres,
        refundedAt: GamaeyaRefundDialogs._toUtcForPickedDay(
          _selectedDate,
          widget.nowCairo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final maxStr = GamaeyaFormatHelper.formatAmount(
      widget.maxAmountPiastres / 100.0,
      isArabic: isArabic,
    );
    final dateText = GamaeyaFormatHelper.formatFullDate(
      _selectedDate,
      l10n,
      isArabic: isArabic,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20.0, 14.0, 20.0, 24.0),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(24.0),
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40.0,
                    height: 4.0,
                    decoration: BoxDecoration(
                      color: AppColors.dividers,
                      borderRadius: BorderRadius.circular(2.0),
                    ),
                  ),
                ),
                const SizedBox(height: 16.0),
                Text(
                  widget.title,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 18.0,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  'الحد الأقصى المتاح: $maxStr جنيه',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13.0,
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 14.0),
                TextField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,]')),
                  ],
                  autofocus: widget.initialAmountEgp == null,
                  onChanged: (_) {
                    if (_errorText != null) {
                      setState(() => _errorText = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'المبلغ (جنيه)',
                    errorText: _errorText,
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                      borderSide: BorderSide(color: AppColors.inputBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 12.0),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime(2020, 1, 1),
                      lastDate: widget.todayDate,
                    );
                    if (picked != null) {
                      setState(() {
                        _selectedDate = DateTime(
                          picked.year,
                          picked.month,
                          picked.day,
                        );
                      });
                    }
                  },
                  borderRadius: BorderRadius.circular(12.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14.0,
                      vertical: 12.0,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: AppColors.inputBorder.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 18.0,
                          color: AppColors.mainGreen,
                        ),
                        const SizedBox(width: 10.0),
                        Expanded(
                          child: Text(
                            'التاريخ: $dateText',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 14.0,
                              fontWeight: FontWeight.w600,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18.0),
                SizedBox(
                  height: 48.0,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.mainGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                    ),
                    child: const Text(
                      'حفظ',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 15.0,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
