import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/arabic_date_helper.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../backup/presentation/providers/backup_providers.dart';
import '../../../expenses/presentation/providers/expense_providers.dart';
import '../../domain/models/expected_income_upcoming_item.dart';
import '../../domain/utils/expected_income_calculator.dart';
import '../providers/expected_income_providers.dart';
import '../utils/expected_income_icon_helper.dart';

/// Bottom sheet for confirming receipt (full or partial) of an expected income occurrence ("استلمت").
class ReceiveExpectedIncomeSheet extends ConsumerStatefulWidget {
  const ReceiveExpectedIncomeSheet({
    super.key,
    required this.item,
  });

  final ExpectedIncomeUpcomingItem item;

  /// Shows the confirmation sheet and returns the created/updated receipt ID if confirmed, or null.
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
  late DateTime _nextDueDate;
  bool _skipNextDueDate = false;
  String? _amountError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: NumberFormatter.formatWithCommas(widget.item.remainingEgp),
    );
    _amountController.addListener(() {
      if (mounted) {
        setState(() {
          _amountError = null;
        });
      }
    });

    final clock = ref.read(expectedIncomeClockProvider);
    final cairoNow = ExpectedIncomeCalculator.nowInCairo(clock());
    final today = DateTime(cairoNow.year, cairoNow.month, cairoNow.day);
    _selectedDate = today;

    final existingNextDue = widget.item.remainingDueDate;
    if (existingNextDue != null) {
      final localNext = DateTime(
        existingNextDue.year,
        existingNextDue.month,
        existingNextDue.day,
      );
      _nextDueDate = localNext.isBefore(today) ? today : localNext;
    } else {
      final nextMonthYear = today.month == 12 ? today.year + 1 : today.year;
      final nextMonth = today.month == 12 ? 1 : today.month + 1;
      final maxDay = DateTime(nextMonthYear, nextMonth + 1, 0).day;
      _nextDueDate = DateTime(
        nextMonthYear,
        nextMonth,
        math.min(today.day, maxDay),
      );
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  DateTime _cairoToday() {
    final clock = ref.read(expectedIncomeClockProvider);
    final cairoNow = ExpectedIncomeCalculator.nowInCairo(clock());
    return DateTime(cairoNow.year, cairoNow.month, cairoNow.day);
  }

  ThemeData _pickerTheme(BuildContext context) {
    return Theme.of(context).copyWith(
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
    );
  }

  Future<void> _pickReceivedDate() async {
    final today = _cairoToday();
    final initial = _selectedDate.isAfter(today) ? today : _selectedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(today.year - 5, 1, 1),
      lastDate: today,
      builder: (context, child) {
        return Theme(
          data: _pickerTheme(context),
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

  Future<void> _pickNextDueDate() async {
    final today = _cairoToday();
    final initial = _nextDueDate.isBefore(today) ? today : _nextDueDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: DateTime(today.year + 5, 12, 31),
      builder: (context, child) {
        return Theme(
          data: _pickerTheme(context),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _nextDueDate = DateTime(picked.year, picked.month, picked.day);
        _skipNextDueDate = false;
      });
    }
  }

  Future<void> _confirm() async {
    if (_isSubmitting) return;
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final parsedEgp = NumberFormatter.parsePositiveInteger(_amountController.text);
    if (parsedEgp == null || parsedEgp <= 0 || parsedEgp > 100000000) {
      setState(() {
        _amountError =
            l10n?.expectedIncomeAmountRequired ?? 'من فضلك اكتب مبلغ صحيح';
      });
      return;
    }

    final amountPiastres = parsedEgp * 100;
    final remainingPiastres = widget.item.remainingAmount;
    if (amountPiastres > remainingPiastres) {
      final remStr = NumberFormatter.formatCurrency(
        widget.item.remainingEgp,
        isArabic: isArabic,
      );
      setState(() {
        _amountError = 'المبلغ أكبر من المتبقي ($remStr جنيه)';
      });
      return;
    }

    setState(() {
      _amountError = null;
      _isSubmitting = true;
    });

    try {
      final clock = ref.read(expectedIncomeClockProvider);
      final cairoNow = ExpectedIncomeCalculator.nowInCairo(clock());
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

      final isPartial = amountPiastres < remainingPiastres;
      final DateTime? nextDueUtc;
      if (isPartial && !_skipNextDueDate) {
        nextDueUtc = ExpectedIncomeCalculator.cairoDateToUtc(
          _nextDueDate.year,
          _nextDueDate.month,
          _nextDueDate.day,
        );
        try {
          final prefs = await SharedPreferences.getInstance();
          final hasAsked =
              prefs.getBool('has_prompted_first_reminder_permission') ?? false;
          if (!hasAsked) {
            await prefs.setBool('has_prompted_first_reminder_permission', true);
            await NotificationService.instance.requestPermissions();
          }
        } catch (_) {}
      } else {
        nextDueUtc = null;
      }

      final repo = ref.read(expectedIncomeRepositoryProvider);
      final receiptId = await repo.confirmReceipt(
        planId: widget.item.plan.id,
        dueDate: widget.item.dueDate,
        amount: amountPiastres,
        receivedAt: receivedAt,
        nextDueDate: nextDueUtc,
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
    } on ArgumentError catch (e) {
      if (mounted) {
        setState(() {
          _amountError = e.message?.toString() ?? 'حدث خطأ في المبلغ';
          _isSubmitting = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  String _formatDateLabel(DateTime date, bool isArabic) {
    final dayStr = isArabic ? date.day.toArabicDigits() : '${date.day}';
    final monthStr = ArabicDateHelper.getMonthName(date.month);
    final yearStr = isArabic ? date.year.toArabicDigits() : '${date.year}';
    return '$dayStr $monthStr $yearStr';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final currencyLabel = l10n?.currencyEgp ?? 'جنيه';
    final today = _cairoToday();

    final selectedYm = ArabicDateHelper.formatYearMonthKey(
      _selectedDate.year,
      _selectedDate.month,
    );
    final monthRemainingAsync = ref.watch(monthRemainingForMonthProvider(selectedYm));

    final enteredEgp =
        NumberFormatter.parsePositiveInteger(_amountController.text) ?? 0;
    final enteredPiastres = enteredEgp * 100;
    final remainingPiastres = widget.item.remainingAmount;
    final remainingEgp = widget.item.remainingEgp;
    final totalEgp = widget.item.plan.amountEgp;

    final isOverRemaining = enteredPiastres > remainingPiastres;
    final overRemainingMsg = isOverRemaining
        ? 'المبلغ أكبر من المتبقي (${NumberFormatter.formatCurrency(remainingEgp, isArabic: isArabic)} $currencyLabel)'
        : null;
    final effectiveAmountError = _amountError ?? overRemainingMsg;

    final isPartial = enteredEgp > 0 && enteredPiastres < remainingPiastres;
    final afterEgp = (remainingPiastres - enteredPiastres) ~/ 100;

    final isSelectedToday = _selectedDate.year == today.year &&
        _selectedDate.month == today.month &&
        _selectedDate.day == today.day;
    final receivedDateLabel = isSelectedToday
        ? (l10n?.expectedIncomeDueToday ?? 'النهاردة')
        : _formatDateLabel(_selectedDate, isArabic);

    final totalStr = NumberFormatter.formatCurrency(totalEgp, isArabic: isArabic);
    final remHeaderStr = NumberFormatter.formatCurrency(
      remainingEgp,
      isArabic: isArabic,
    );
    final iconData = ExpectedIncomeIconHelper.resolveIcon(widget.item.plan.name);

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

                // Header with icon, "استلمت <name>؟", and total · remaining subtitle
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'استلمت ',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 19.0,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.text,
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  widget.item.plan.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 19.0,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.text,
                                  ),
                                ),
                              ),
                              Text(
                                '؟',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 19.0,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.text,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            'الإجمالي $totalStr $currencyLabel · متبقي $remHeaderStr',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 13.0,
                              fontWeight: FontWeight.w500,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16.0),

                // Card 1: Amount & Received Date
                Container(
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(18.0),
                    border: Border.all(color: AppColors.subtleBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'المبلغ اللي استلمته',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 8.0),
                      TextFormField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9٠-٩,،]'),
                          ),
                          ThousandsSeparatorInputFormatter(),
                        ],
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 22.0,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkGreen,
                        ),
                        decoration: InputDecoration(
                          errorText: effectiveAmountError,
                          errorStyle: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                          suffixText: currencyLabel,
                          suffixStyle: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 16.0,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkGreen,
                          ),
                          filled: true,
                          fillColor: AppColors.subtleBox,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14.0),
                            borderSide: BorderSide(color: AppColors.subtleBorder),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14.0),
                            borderSide: BorderSide(color: AppColors.subtleBorder),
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
                      if (effectiveAmountError == null) ...[
                        const SizedBox(height: 8.0),
                        Text(
                          'المبلغ مكتوب بالكامل، قلّله لو استلمت جزء بس.',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 12.0,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12.0),
                      Divider(height: 1.0, color: AppColors.dividers),
                      const SizedBox(height: 6.0),
                      InkWell(
                        onTap: _pickReceivedDate,
                        borderRadius: BorderRadius.circular(10.0),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44.0),
                          padding: const EdgeInsets.symmetric(vertical: 6.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                l10n?.expectedIncomeReceiveDateLabel ??
                                    'تاريخ الاستلام',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                              Text(
                                receivedDateLabel,
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Card 2: Remaining Due Date Question (only when partial)
                if (isPartial) ...[
                  const SizedBox(height: 12.0),
                  Container(
                    padding: const EdgeInsets.all(16.0),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(18.0),
                      border: Border.all(color: AppColors.subtleBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'الباقي ${NumberFormatter.formatCurrency(afterEgp, isArabic: isArabic)} $currencyLabel، هتستلمه إمتى؟',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 15.0,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 10.0),
                        InkWell(
                          onTap: _pickNextDueDate,
                          borderRadius: BorderRadius.circular(14.0),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48.0),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14.0,
                              vertical: 12.0,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.subtleBox,
                              borderRadius: BorderRadius.circular(14.0),
                              border: Border.all(
                                color: !_skipNextDueDate
                                    ? AppColors.mainGreen.withValues(alpha: 0.4)
                                    : AppColors.subtleBorder,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _skipNextDueDate
                                      ? 'اختار ميعاد (اختياري)'
                                      : _formatDateLabel(_nextDueDate, isArabic),
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: _skipNextDueDate
                                        ? AppColors.secondaryText
                                        : AppColors.text,
                                  ),
                                ),
                                if (!_skipNextDueDate)
                                  Text(
                                    'هنفكّرك بيه',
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
                        ),
                        const SizedBox(height: 6.0),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            onPressed: () {
                              setState(() {
                                _skipNextDueDate = !_skipNextDueDate;
                              });
                            },
                            style: TextButton.styleFrom(
                              minimumSize: const Size(44.0, 44.0),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12.0,
                                vertical: 8.0,
                              ),
                              backgroundColor: _skipNextDueDate
                                  ? AppColors.subtleButton
                                  : Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.0),
                              ),
                            ),
                            child: Text(
                              'مش دلوقتي',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 14.0,
                                fontWeight: _skipNextDueDate
                                    ? FontWeight.bold
                                    : FontWeight.w600,
                                color: _skipNextDueDate
                                    ? AppColors.text
                                    : AppColors.secondaryText,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14.0),

                // Remaining Preview Banner
                monthRemainingAsync.when(
                  data: (rem) {
                    final currentEgp = rem.remaining ~/ 100;
                    final nextEgp = currentEgp + enteredEgp;
                    final fromStr =
                        '${NumberFormatter.formatCurrency(currentEgp, isArabic: isArabic)} $currencyLabel';
                    final toStr =
                        '${NumberFormatter.formatCurrency(nextEgp, isArabic: isArabic)} $currencyLabel';

                    final String previewText;
                    if (isPartial) {
                      final enteredStr =
                          '${NumberFormatter.formatCurrency(enteredEgp, isArabic: isArabic)} $currencyLabel';
                      final afterStr =
                          '${NumberFormatter.formatCurrency(afterEgp, isArabic: isArabic)} $currencyLabel';
                      previewText =
                          'هيتسجّل دخل $enteredStr والمتبقي هيزيد من $fromStr إلى $toStr. ويفضل $afterStr من ${widget.item.plan.name}.';
                    } else {
                      previewText = l10n?.expectedIncomeRemainingPreview(
                            fromStr,
                            toStr,
                          ) ??
                          'المتبقي هيبقى من $fromStr إلى $toStr';
                    }

                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14.0,
                        vertical: 12.0,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightGreen,
                        borderRadius: BorderRadius.circular(14.0),
                      ),
                      child: Text(
                        previewText,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 13.0,
                          fontWeight: FontWeight.w600,
                          color: AppColors.darkGreen,
                          height: 1.45,
                        ),
                      ),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 18.0),

                // Side-by-side Action Buttons: "لسه" (Start) + "تأكيد الاستلام" (End)
                Row(
                  children: [
                    SizedBox(
                      width: 108.0,
                      child: OutlinedButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.card,
                          foregroundColor: AppColors.text,
                          side: BorderSide(color: AppColors.subtleBorder),
                          minimumSize: const Size(44.0, 50.0),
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
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: ElevatedButton(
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
                                l10n?.expectedIncomeConfirmReceive ??
                                    'تأكيد الاستلام',
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 16.0,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
