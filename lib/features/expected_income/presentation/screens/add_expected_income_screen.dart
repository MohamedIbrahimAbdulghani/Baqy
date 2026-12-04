import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/utils/arabic_date_helper.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../core/widgets/action_feedback_dialog.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../backup/presentation/providers/backup_providers.dart';
import '../../domain/models/expected_income_frequency.dart';
import '../../domain/models/expected_income_plan.dart';
import '../../domain/utils/expected_income_calculator.dart';
import '../providers/expected_income_providers.dart';

/// Form screen for adding or editing an expected income plan ("دخل متوقع جديد").
class AddExpectedIncomeScreen extends ConsumerStatefulWidget {
  const AddExpectedIncomeScreen({
    super.key,
    this.planToEdit,
  });

  final ExpectedIncomePlan? planToEdit;

  @override
  ConsumerState<AddExpectedIncomeScreen> createState() =>
      _AddExpectedIncomeScreenState();
}

class _AddExpectedIncomeScreenState
    extends ConsumerState<AddExpectedIncomeScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  late ExpectedIncomeFrequency _frequency;
  late DateTime _firstDueDate;
  late bool _reminderEnabled;
  late int _reminderOffsetDays; // 0, 1, or 3

  String? _nameError;
  String? _amountError;
  bool _isSaving = false;
  bool _hasActivePartial = false;
  DateTime? _partialNextDueDate;

  bool get _isEdit => widget.planToEdit != null;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(() {
      if (mounted) setState(() {});
    });

    final edit = widget.planToEdit;
    if (edit != null) {
      _nameController.text = edit.name;
      _amountController.text = NumberFormatter.formatWithCommas(edit.amountEgp);
      _frequency = edit.frequency;
      final cal = ExpectedIncomeCalculator.toCairoCalendarDate(edit.firstDueDate);
      _firstDueDate = DateTime(cal.year, cal.month, cal.day);
      _reminderEnabled = edit.reminderEnabled;
      _reminderOffsetDays = edit.reminderOffsetDays;
      _loadPartialState(edit.id);
    } else {
      final cairoNow = ExpectedIncomeCalculator.nowInCairo();
      _frequency = ExpectedIncomeFrequency.monthly;
      _firstDueDate = DateTime(cairoNow.year, cairoNow.month, cairoNow.day);
      _reminderEnabled = true;
      _reminderOffsetDays = 1;
    }
  }

  Future<void> _loadPartialState(int planId) async {
    try {
      final receipts = await ref.read(expectedIncomeRepositoryProvider).getAllReceipts();
      for (final r in receipts) {
        if (r.planId == planId && r.isPartial && r.parts.isNotEmpty) {
          if (mounted) {
            setState(() {
              _hasActivePartial = true;
              if (r.nextDueDate != null) {
                final cal = ExpectedIncomeCalculator.toCairoCalendarDate(r.nextDueDate!);
                _partialNextDueDate = DateTime(cal.year, cal.month, cal.day);
              } else {
                _partialNextDueDate = null;
              }
            });
          }
          return;
        }
      }
    } catch (_) {}
  }

  Future<void> _pickPartialNextDueDate() async {
    final cairoNow = ExpectedIncomeCalculator.nowInCairo();
    final today = DateTime(cairoNow.year, cairoNow.month, cairoNow.day);
    final initial = (_partialNextDueDate != null && !_partialNextDueDate!.isBefore(today))
        ? _partialNextDueDate!
        : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: DateTime(today.year + 5, 12, 31),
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
        _partialNextDueDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final cairoNow = ExpectedIncomeCalculator.nowInCairo();
    final firstDate = DateTime(cairoNow.year, 1, 1);
    final lastDate = DateTime(cairoNow.year, 12, 31);
    final initial = _firstDueDate.isBefore(firstDate)
        ? firstDate
        : (_firstDueDate.isAfter(lastDate) ? lastDate : _firstDueDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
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
        _firstDueDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final l10n = AppLocalizations.of(context);

    final sanitizedName = _nameController.text
        .replaceAll(RegExp(r'[\x00-\x1F\x7F-\x9F]'), '')
        .trim();
    final parsedEgp =
        NumberFormatter.parsePositiveInteger(_amountController.text);

    String? nameErr;
    String? amountErr;

    if (sanitizedName.isEmpty) {
      nameErr = l10n?.expectedIncomeNameRequired ?? 'من فضلك اكتب الاسم';
    } else if (sanitizedName.length > 40) {
      nameErr = 'الاسم يجب ألا يتجاوز ٤٠ حرفاً';
    }

    if (parsedEgp == null || parsedEgp <= 0 || parsedEgp > 100000000) {
      amountErr =
          l10n?.expectedIncomeAmountRequired ?? 'من فضلك اكتب مبلغ صحيح';
    }

    if (nameErr != null || amountErr != null) {
      setState(() {
        _nameError = nameErr;
        _amountError = amountErr;
      });
      return;
    }

    setState(() {
      _nameError = null;
      _amountError = null;
      _isSaving = true;
    });

    try {
      if (_reminderEnabled) {
        final prefs = await SharedPreferences.getInstance();
        final hasAsked =
            prefs.getBool('has_prompted_first_reminder_permission') ?? false;
        if (!hasAsked) {
          await prefs.setBool('has_prompted_first_reminder_permission', true);
          await NotificationService.instance.requestPermissions();
        }
      }

      final repo = ref.read(expectedIncomeRepositoryProvider);
      final amountPiastres =
          _hasActivePartial ? widget.planToEdit!.amount : (parsedEgp! * 100);

      if (_isEdit) {
        await repo.updatePlan(
          id: widget.planToEdit!.id,
          name: sanitizedName,
          amount: amountPiastres,
          frequency: _frequency,
          firstDueDate: _firstDueDate,
          reminderEnabled: _reminderEnabled,
          reminderOffsetDays: _reminderOffsetDays,
          partialNextDueDate: _partialNextDueDate,
          updatePartialNextDueDate: _hasActivePartial,
        );
      } else {
        await repo.addPlan(
          name: sanitizedName,
          amount: amountPiastres,
          frequency: _frequency,
          firstDueDate: _firstDueDate,
          reminderEnabled: _reminderEnabled,
          reminderOffsetDays: _reminderOffsetDays,
        );
      }

      try {
        ref.read(backupSyncControllerProvider)?.flush();
      } catch (_) {}

      if (mounted) {
        setState(() => _isSaving = false);
        final currencyLabel = l10n?.currencyEgp ?? 'جنيه';
        final amountStr =
            '${NumberFormatter.formatCurrency(parsedEgp)} $currencyLabel';
        await ActionFeedbackDialog.show(
          context: context,
          type: _isEdit ? ActionFeedbackType.updated : ActionFeedbackType.added,
          title: _isEdit
              ? 'تم تعديل الدخل المتوقع بنجاح'
              : 'تمت إضافة الدخل المتوقع بنجاح',
          subtitle: _isEdit
              ? 'تم تحديث «$sanitizedName» بمبلغ $amountStr للمواعيد الجاية.'
              : 'تمت إضافة «$sanitizedName» ($amountStr) ومش هيأثر على المتبقي غير لما تدوس «استلمت».',
        );
        if (mounted) {
          final router = GoRouter.maybeOf(context);
          if (router != null && router.canPop()) {
            router.pop();
          } else if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  String _previewText(AppLocalizations? l10n, bool isArabic) {
    final amountEgp =
        NumberFormatter.parsePositiveInteger(_amountController.text) ?? 0;
    final amountStr = NumberFormatter.formatCurrency(
      amountEgp,
      isArabic: isArabic,
    );
    final currencyLabel = l10n?.currencyEgp ?? 'جنيه';
    final monthName = ArabicDateHelper.getMonthName(_firstDueDate.month);
    final yearStr = isArabic
        ? _firstDueDate.year.toArabicDigits()
        : '${_firstDueDate.year}';

    final String freqPhrase;
    switch (_frequency) {
      case ExpectedIncomeFrequency.monthly:
        freqPhrase = 'وبعدها كل شهر';
      case ExpectedIncomeFrequency.quarterly:
        freqPhrase = 'وبعدها كل ٣ شهور';
      case ExpectedIncomeFrequency.semiannual:
        freqPhrase = 'وبعدها كل ٦ شهور';
      case ExpectedIncomeFrequency.yearly:
        freqPhrase = 'وبعدها كل سنة';
      case ExpectedIncomeFrequency.once:
        freqPhrase = 'مرة واحدة';
    }

    if (amountEgp <= 0) {
      return 'ومش هيأثّر على المتبقي غير لما تدوس «استلمت».';
    }

    return 'هيظهر $amountStr $currencyLabel في $monthName $yearStr، $freqPhrase.\nومش هيأثّر على المتبقي غير لما تدوس «استلمت».';
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(themeModeProvider);
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final dayStr = isArabic
        ? _firstDueDate.day.toArabicDigits()
        : '${_firstDueDate.day}';
    final monthStr = ArabicDateHelper.getMonthName(_firstDueDate.month);
    final yearStr = isArabic
        ? _firstDueDate.year.toArabicDigits()
        : '${_firstDueDate.year}';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              // Top Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(12.0, 12.0, 20.0, 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _isEdit
                          ? (l10n?.expectedIncomeEditTitle ?? 'تعديل دخل متوقع')
                          : (l10n?.expectedIncomeNewTitle ?? 'دخل متوقع جديد'),
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 22.0,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: Icon(
                        Icons.close_rounded,
                        color: AppColors.text,
                        size: 24.0,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 44.0,
                        minHeight: 44.0,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20.0, 8.0, 20.0, 20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Main Details Card
                      Container(
                        padding: const EdgeInsets.all(18.0),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(20.0),
                          border: Border.all(color: AppColors.subtleBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l10n?.expectedIncomeNameLabel ?? 'الاسم',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.secondaryText,
                              ),
                            ),
                            const SizedBox(height: 6.0),
                            TextFormField(
                              controller: _nameController,
                              maxLength: 40,
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 16.0,
                                fontWeight: FontWeight.w600,
                                color: AppColors.text,
                              ),
                              decoration: InputDecoration(
                                counterText: '',
                                hintText: l10n?.expectedIncomeNameHint ??
                                    'مثلاً: إيجار الشقة',
                                hintStyle: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  color: AppColors.secondaryText.withValues(alpha: 0.7),
                                ),
                                errorText: _nameError,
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
                            const SizedBox(height: 16.0),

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
                              enabled: !_hasActivePartial,
                              readOnly: _hasActivePartial,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9٠-٩,،]'),
                                ),
                                ThousandsSeparatorInputFormatter(),
                              ],
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 18.0,
                                fontWeight: FontWeight.bold,
                                color: _hasActivePartial
                                    ? AppColors.secondaryText
                                    : AppColors.darkGreen,
                              ),
                              decoration: InputDecoration(
                                suffixText: l10n?.currencyEgp ?? 'جنيه',
                                suffixStyle: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 15.0,
                                  fontWeight: FontWeight.bold,
                                  color: _hasActivePartial
                                      ? AppColors.secondaryText
                                      : AppColors.darkGreen,
                                ),
                                errorText: _amountError,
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
                                disabledBorder: OutlineInputBorder(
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
                            if (_hasActivePartial) ...[
                              const SizedBox(height: 6.0),
                              Text(
                                'المبلغ مقفول عشان استلمت جزء منه',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                            ],
                            const SizedBox(height: 16.0),

                            Text(
                              l10n?.expectedIncomeFrequencyLabel ?? 'بيجي كل',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.secondaryText,
                              ),
                            ),
                            const SizedBox(height: 8.0),
                            Wrap(
                              spacing: 8.0,
                              runSpacing: 8.0,
                              children: [
                                _OptionPillChip(
                                  label: l10n?.expectedIncomeFreqMonthly ?? 'كل شهر',
                                  selected: _frequency == ExpectedIncomeFrequency.monthly,
                                  onTap: () => setState(() {
                                    _frequency = ExpectedIncomeFrequency.monthly;
                                  }),
                                ),
                                _OptionPillChip(
                                  label: l10n?.expectedIncomeFreqQuarterly ?? 'كل ٣ شهور',
                                  selected: _frequency == ExpectedIncomeFrequency.quarterly,
                                  onTap: () => setState(() {
                                    _frequency = ExpectedIncomeFrequency.quarterly;
                                  }),
                                ),
                                _OptionPillChip(
                                  label: l10n?.expectedIncomeFreqSemiannual ?? 'كل ٦ شهور',
                                  selected: _frequency == ExpectedIncomeFrequency.semiannual,
                                  onTap: () => setState(() {
                                    _frequency = ExpectedIncomeFrequency.semiannual;
                                  }),
                                ),
                                _OptionPillChip(
                                  label: l10n?.expectedIncomeFreqYearly ?? 'كل سنة',
                                  selected: _frequency == ExpectedIncomeFrequency.yearly,
                                  onTap: () => setState(() {
                                    _frequency = ExpectedIncomeFrequency.yearly;
                                  }),
                                ),
                                _OptionPillChip(
                                  label: l10n?.expectedIncomeFreqOnce ?? 'مرة واحدة',
                                  selected: _frequency == ExpectedIncomeFrequency.once,
                                  onTap: () => setState(() {
                                    _frequency = ExpectedIncomeFrequency.once;
                                  }),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16.0),

                            Text(
                              l10n?.expectedIncomeFirstDueLabel ?? 'ميعاد الاستلام',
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
                                  color: AppColors.subtleBox,
                                  borderRadius: BorderRadius.circular(14.0),
                                  border: Border.all(color: AppColors.subtleBorder),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '$dayStr $monthStr $yearStr',
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 16.0,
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
                            if (_hasActivePartial) ...[
                              const SizedBox(height: 16.0),
                              Text(
                                'ميعاد استلام الباقي',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                              const SizedBox(height: 6.0),
                              InkWell(
                                onTap: _pickPartialNextDueDate,
                                borderRadius: BorderRadius.circular(14.0),
                                child: Container(
                                  constraints: const BoxConstraints(minHeight: 50.0),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14.0,
                                    vertical: 12.0,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.subtleBox,
                                    borderRadius: BorderRadius.circular(14.0),
                                    border: Border.all(color: AppColors.subtleBorder),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        _partialNextDueDate != null
                                            ? '${isArabic ? _partialNextDueDate!.day.toArabicDigits() : _partialNextDueDate!.day} ${ArabicDateHelper.getMonthName(_partialNextDueDate!.month)} ${isArabic ? _partialNextDueDate!.year.toArabicDigits() : _partialNextDueDate!.year}'
                                            : 'مش دلوقتي (بدون ميعاد)',
                                        style: TextStyle(
                                          fontFamily: AppTheme.fontFamily,
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w600,
                                          color: _partialNextDueDate != null
                                              ? AppColors.text
                                              : AppColors.secondaryText,
                                        ),
                                      ),
                                      if (_partialNextDueDate != null)
                                        TextButton(
                                          onPressed: () {
                                            setState(() {
                                              _partialNextDueDate = null;
                                            });
                                          },
                                          style: TextButton.styleFrom(
                                            minimumSize: const Size(44.0, 36.0),
                                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                          ),
                                          child: Text(
                                            'مش دلوقتي',
                                            style: TextStyle(
                                              fontFamily: AppTheme.fontFamily,
                                              fontSize: 13.0,
                                              color: AppColors.secondaryText,
                                            ),
                                          ),
                                        )
                                      else
                                        Icon(
                                          Icons.calendar_today_outlined,
                                          size: 18.0,
                                          color: AppColors.secondaryText,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16.0),

                      // Reminder Card
                      Container(
                        padding: const EdgeInsets.all(18.0),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(20.0),
                          border: Border.all(color: AppColors.subtleBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l10n?.expectedIncomeRemindMe ?? 'ذكّرني',
                                        style: TextStyle(
                                          fontFamily: AppTheme.fontFamily,
                                          fontSize: 16.0,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.text,
                                        ),
                                      ),
                                      Text(
                                        l10n?.expectedIncomeRemindOptional ??
                                            'اختياري، تقدر تقفله',
                                        style: TextStyle(
                                          fontFamily: AppTheme.fontFamily,
                                          fontSize: 12.5,
                                          color: AppColors.secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: _reminderEnabled,
                                  activeThumbColor: Colors.white,
                                  activeTrackColor: AppColors.mainGreen,
                                  onChanged: (val) {
                                    setState(() {
                                      _reminderEnabled = val;
                                    });
                                  },
                                ),
                              ],
                            ),
                            if (_reminderEnabled) ...[
                              const SizedBox(height: 14.0),
                              Row(
                                children: [
                                  Expanded(
                                    child: _OptionPillChip(
                                      label: l10n?.expectedIncomeOffsetOnDay ??
                                          'يوم الميعاد',
                                      selected: _reminderOffsetDays == 0,
                                      onTap: () => setState(() {
                                        _reminderOffsetDays = 0;
                                      }),
                                    ),
                                  ),
                                  const SizedBox(width: 8.0),
                                  Expanded(
                                    child: _OptionPillChip(
                                      label: l10n?.expectedIncomeOffsetOneDay ??
                                          'قبلها بيوم',
                                      selected: _reminderOffsetDays == 1,
                                      onTap: () => setState(() {
                                        _reminderOffsetDays = 1;
                                      }),
                                    ),
                                  ),
                                  const SizedBox(width: 8.0),
                                  Expanded(
                                    child: _OptionPillChip(
                                      label: l10n?.expectedIncomeOffsetThreeDays ??
                                          'قبلها بـ ٣ أيام',
                                      selected: _reminderOffsetDays == 3,
                                      onTap: () => setState(() {
                                        _reminderOffsetDays = 3;
                                      }),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (_hasActivePartial) ...[
                              const SizedBox(height: 16.0),
                              Text(
                                'ميعاد استلام الباقي',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                              const SizedBox(height: 6.0),
                              InkWell(
                                onTap: _pickPartialNextDueDate,
                                borderRadius: BorderRadius.circular(14.0),
                                child: Container(
                                  constraints: const BoxConstraints(minHeight: 50.0),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14.0,
                                    vertical: 12.0,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.subtleBox,
                                    borderRadius: BorderRadius.circular(14.0),
                                    border: Border.all(color: AppColors.subtleBorder),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        _partialNextDueDate != null
                                            ? '${isArabic ? _partialNextDueDate!.day.toArabicDigits() : _partialNextDueDate!.day} ${ArabicDateHelper.getMonthName(_partialNextDueDate!.month)} ${isArabic ? _partialNextDueDate!.year.toArabicDigits() : _partialNextDueDate!.year}'
                                            : 'مش دلوقتي (بدون ميعاد)',
                                        style: TextStyle(
                                          fontFamily: AppTheme.fontFamily,
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w600,
                                          color: _partialNextDueDate != null
                                              ? AppColors.text
                                              : AppColors.secondaryText,
                                        ),
                                      ),
                                      if (_partialNextDueDate != null)
                                        TextButton(
                                          onPressed: () {
                                            setState(() {
                                              _partialNextDueDate = null;
                                            });
                                          },
                                          style: TextButton.styleFrom(
                                            minimumSize: const Size(44.0, 36.0),
                                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                          ),
                                          child: Text(
                                            'مش دلوقتي',
                                            style: TextStyle(
                                              fontFamily: AppTheme.fontFamily,
                                              fontSize: 13.0,
                                              color: AppColors.secondaryText,
                                            ),
                                          ),
                                        )
                                      else
                                        Icon(
                                          Icons.calendar_today_outlined,
                                          size: 18.0,
                                          color: AppColors.secondaryText,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16.0),

                      // Preview Banner
                      Container(
                        padding: const EdgeInsets.all(14.0),
                        decoration: BoxDecoration(
                          color: AppColors.lightGreen,
                          borderRadius: BorderRadius.circular(14.0),
                        ),
                        child: Text(
                          _previewText(l10n, isArabic),
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 13.0,
                            fontWeight: FontWeight.w500,
                            color: AppColors.text,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Save Button
              Padding(
                padding: const EdgeInsets.fromLTRB(20.0, 8.0, 20.0, 16.0),
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.mainGreen,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 52.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18.0),
                    ),
                    elevation: 0,
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22.0,
                          height: 22.0,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.0,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          l10n?.save ?? 'حفظ',
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 16.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionPillChip extends StatelessWidget {
  const _OptionPillChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.lightGreen : AppColors.subtleBox,
      borderRadius: BorderRadius.circular(22.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22.0),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44.0),
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22.0),
            border: Border.all(
              color: selected ? AppColors.mainGreen : AppColors.subtleBorder,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  color: selected ? AppColors.darkGreen : AppColors.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
