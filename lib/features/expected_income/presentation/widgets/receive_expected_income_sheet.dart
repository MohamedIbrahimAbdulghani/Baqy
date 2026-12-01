import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/arabic_date_helper.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../backup/presentation/providers/backup_providers.dart';
import '../../../expenses/presentation/providers/expense_providers.dart';
import '../../domain/models/expected_income_upcoming_item.dart';
import '../../domain/utils/expected_income_calculator.dart';
import '../providers/expected_income_providers.dart';

/// Bottom sheet for confirming receipt of an expected income occurrence ("استلمت").
class ReceiveExpectedIncomeSheet extends ConsumerStatefulWidget {
  const ReceiveExpectedIncomeSheet({
    super.key,
    required this.item,
  });

  final ExpectedIncomeUpcomingItem item;

  /// Shows the confirmation sheet and returns the created receipt ID if confirmed, or null.
  static Future<int?> show({
    required BuildContext context,
    required ExpectedIncomeUpcomingItem item,
  }) {
    return showModalBottomSheet<int?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ReceiveExpectedIncomeSheet(item: item),
    );
  }

  @override
  ConsumerState<ReceiveExpectedIncomeSheet> createState() =>
      _ReceiveExpectedIncomeSheetState();
}

class _ReceiveExpectedIncomeSheetState
    extends ConsumerState<ReceiveExpectedIncomeSheet> {
  late final TextEditingController _amountController;
  late DateTime _selectedDate;
  String? _amountError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: NumberFormatter.formatWithCommas(widget.item.plan.amountEgp),
    );
    _amountController.addListener(() {
      if (mounted) setState(() {});
    });
    final cairoNow = ExpectedIncomeCalculator.nowInCairo();
    _selectedDate = DateTime(cairoNow.year, cairoNow.month, cairoNow.day);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final cairoNow = ExpectedIncomeCalculator.nowInCairo();
    final today = DateTime(cairoNow.year, cairoNow.month, cairoNow.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(today.year - 5, 1, 1),
      lastDate: DateTime(today.year + 10, 12, 31),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: AppColors.isDark
                ? ColorScheme.dark(
                    primary: AppColors.mainGreen,
                    onPrimary: Colors.white,
                    surface: AppColors.card,
                    onSurface: AppColors.text,
                  )
                : ColorScheme.light(
                    primary: AppColors.mainGreen,
                    onPrimary: Colors.white,
                    surface: AppColors.card,
                    onSurface: AppColors.text,
                  ),
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _confirm() async {
    if (_isSubmitting) return;

    final parsedEgp = NumberFormatter.parsePositiveInteger(_amountController.text);
    if (parsedEgp == null || parsedEgp <= 0 || parsedEgp > 100000000) {
      final l10n = AppLocalizations.of(context);
      setState(() {
        _amountError =
            l10n?.expectedIncomeAmountRequired ?? 'من فضلك اكتب مبلغ صحيح';
      });
      return;
    }

    setState(() {
      _amountError = null;
      _isSubmitting = true;
    });

    try {
      final cairoNow = ExpectedIncomeCalculator.nowInCairo();
      final isToday = _selectedDate.year == cairoNow.year &&
          _selectedDate.month == cairoNow.month &&
          _selectedDate.day == cairoNow.day;

      final receivedAt = isToday
          ? cairoNow.toUtc()
          : ExpectedIncomeCalculator.cairoDateToUtc(
              _selectedDate.year,
              _selectedDate.month,
              _selectedDate.day,
            ).add(const Duration(hours: 12));

      final repo = ref.read(expectedIncomeRepositoryProvider);
      final receiptId = await repo.confirmReceipt(
        planId: widget.item.plan.id,
        dueDate: widget.item.dueDate,
        amount: parsedEgp * 100,
        receivedAt: receivedAt,
      );

      ref.invalidate(currentMonthRemainingProvider);
      ref.invalidate(recentTransactionsProvider);
      ref.invalidate(yearsWithDataProvider);
      final ym = ArabicDateHelper.formatYearMonthKey(
        _selectedDate.year,
        _selectedDate.month,
      );
      ref.invalidate(monthRemainingForMonthProvider(ym));
      ref.invalidate(monthsWithDataProvider(_selectedDate.year));
      try {
        ref.read(backupSyncControllerProvider)?.flush();
      } catch (_) {}

      if (mounted) {
        Navigator.of(context).pop(receiptId);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final selectedYm = ArabicDateHelper.formatYearMonthKey(
      _selectedDate.year,
      _selectedDate.month,
    );
    final monthRemainingAsync = ref.watch(monthRemainingForMonthProvider(selectedYm));

    final enteredEgp =
        NumberFormatter.parsePositiveInteger(_amountController.text) ?? 0;

    final dayStr = isArabic
        ? _selectedDate.day.toArabicDigits()
        : '${_selectedDate.day}';
    final monthStr = ArabicDateHelper.getMonthName(_selectedDate.month);
    final yearStr = isArabic
        ? _selectedDate.year.toArabicDigits()
        : '${_selectedDate.year}';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        margin: EdgeInsets.only(bottom: bottomInset),
        padding: const EdgeInsets.fromLTRB(20.0, 14.0, 20.0, 20.0),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24.0)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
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

                // Plan Name Title
                Text(
                  widget.item.plan.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 20.0,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 18.0),

                // Amount Field
                Text(
                  l10n?.expectedIncomeAmountLabel ?? 'المبلغ',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 6.0),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩,،]')),
                    ThousandsSeparatorInputFormatter(),
                  ],
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 18.0,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkGreen,
                  ),
                  decoration: InputDecoration(
                    errorText: _amountError,
                    suffixText: l10n?.currencyEgp ?? 'جنيه',
                    suffixStyle: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondaryText,
                    ),
                    filled: true,
                    fillColor: AppColors.inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14.0),
                      borderSide: BorderSide(color: AppColors.inputBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14.0),
                      borderSide: BorderSide(color: AppColors.inputBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14.0),
                      borderSide: const BorderSide(
                        color: AppColors.mainGreen,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14.0),

                // Date Field
                Text(
                  l10n?.expectedIncomeReceiveDateLabel ?? 'تاريخ الاستلام',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 6.0),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(14.0),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 50.0),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14.0,
                      vertical: 12.0,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.inputFill,
                      borderRadius: BorderRadius.circular(14.0),
                      border: Border.all(color: AppColors.inputBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$dayStr $monthStr $yearStr',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 18.0,
                          color: AppColors.secondaryText,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16.0),

                // Remaining Preview Line ("المتبقي هيبقى من X إلى Y")
                monthRemainingAsync.when(
                  data: (rem) {
                    final currentEgp = rem.remaining ~/ 100;
                    final nextEgp = currentEgp + enteredEgp;
                    final currencyLabel = l10n?.currencyEgp ?? 'جنيه';
                    final fromStr =
                        '${NumberFormatter.formatCurrency(currentEgp, isArabic: isArabic)} $currencyLabel';
                    final toStr =
                        '${NumberFormatter.formatCurrency(nextEgp, isArabic: isArabic)} $currencyLabel';
                    final previewText = l10n?.expectedIncomeRemainingPreview(
                          fromStr,
                          toStr,
                        ) ??
                        'المتبقي هيبقى من $fromStr إلى $toStr';

                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14.0,
                        vertical: 12.0,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightGreen,
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      child: Text(
                        previewText,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.darkGreen,
                        ),
                      ),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 20.0),

                // Green Confirm Button
                ElevatedButton(
                  onPressed: _isSubmitting ? null : _confirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.mainGreen,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        AppColors.mainGreen.withValues(alpha: 0.5),
                    minimumSize: const Size(double.infinity, 50.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.0),
                    ),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20.0,
                          height: 20.0,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.0,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          l10n?.expectedIncomeConfirmReceive ?? 'تأكيد الاستلام',
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 16.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
                const SizedBox(height: 10.0),

                // Light "لسه" Button
                TextButton(
                  onPressed:
                      _isSubmitting ? null : () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.subtleButton,
                    foregroundColor: AppColors.text,
                    minimumSize: const Size(double.infinity, 48.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.0),
                    ),
                  ),
                  child: Text(
                    l10n?.expectedIncomeNotYet ?? 'لسه',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 15.0,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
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
