import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../core/widgets/action_feedback_dialog.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/exceptions/gamaeya_exceptions.dart';
import '../../domain/models/gamaeya_item.dart';
import '../../domain/utils/gamaeya_notification_calculator.dart';
import '../providers/gamaeya_providers.dart';
import '../utils/gamaeya_format_helper.dart';

class AddGamaeyaScreen extends ConsumerStatefulWidget {
  const AddGamaeyaScreen({
    super.key,
    this.gamaeyaToEdit,
  });

  final GamaeyaItem? gamaeyaToEdit;

  @override
  ConsumerState<AddGamaeyaScreen> createState() => _AddGamaeyaScreenState();
}

class _AddGamaeyaScreenState extends ConsumerState<AddGamaeyaScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _monthlyController;
  late final TextEditingController _totalMonthsController;
  late final TextEditingController _payoutTurnController;
  late final TextEditingController _payoutAmountController;
  late DateTime _startDate;
  late bool _reminderEnabled;
  late int _reminderOffsetDays; // 0, 1, or 3

  bool _isPayoutManuallyEdited = false;
  bool _isProgrammaticPayoutUpdate = false;
  bool _isSaving = false;

  String? _nameError;
  String? _monthlyError;
  String? _monthsError;
  String? _turnError;
  String? _payoutError;

  bool get _isEditing => widget.gamaeyaToEdit != null;
  bool get _isCancelledOrCompleted =>
      _isEditing &&
      (widget.gamaeyaToEdit!.isCancelled || widget.gamaeyaToEdit!.isCompleted);
  bool get _hasPaidInstallments =>
      _isEditing && widget.gamaeyaToEdit!.paidCount > 0;
  bool get _hasReceivedPayout =>
      _isEditing && widget.gamaeyaToEdit!.hasReceivedPayout;
  bool get _areScheduleFieldsLocked =>
      _isCancelledOrCompleted || _hasPaidInstallments || _hasReceivedPayout;
  bool get _isPayoutTurnLocked => _isCancelledOrCompleted || _hasReceivedPayout;
  bool get _isNameLocked => _isCancelledOrCompleted;

  @override
  void initState() {
    super.initState();
    final editing = widget.gamaeyaToEdit;
    if (editing != null) {
      _nameController = TextEditingController(text: editing.name);
      _monthlyController = TextEditingController(
        text: GamaeyaFormatHelper.formatInputAmount(editing.monthlyAmount),
      );
      _totalMonthsController = TextEditingController(
        text: editing.totalMonths.toString(),
      );
      _payoutTurnController = TextEditingController(
        text: editing.payoutTurn.toString(),
      );
      _payoutAmountController = TextEditingController(
        text: GamaeyaFormatHelper.formatInputAmount(editing.payoutAmount),
      );
      _startDate = editing.startDate;
      _reminderEnabled = editing.reminderEnabled;
      _reminderOffsetDays = editing.reminderOffsetDays;
      _isPayoutManuallyEdited =
          (editing.payoutAmount - (editing.monthlyAmount * editing.totalMonths))
                  .abs() >
              0.01;
    } else {
      _nameController = TextEditingController();
      _monthlyController = TextEditingController();
      _totalMonthsController = TextEditingController();
      _payoutTurnController = TextEditingController();
      _payoutAmountController = TextEditingController();
      _startDate = DateTime.now();
      _reminderEnabled = true;
      _reminderOffsetDays = 1;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _monthlyController.dispose();
    _totalMonthsController.dispose();
    _payoutTurnController.dispose();
    _payoutAmountController.dispose();
    super.dispose();
  }

  void _syncAutoPayout() {
    if (_isPayoutManuallyEdited) return;
    final monthly =
        GamaeyaFormatHelper.parsePositiveDouble(_monthlyController.text);
    final months =
        NumberFormatter.parsePositiveInteger(_totalMonthsController.text);

    _isProgrammaticPayoutUpdate = true;
    if (monthly != null && months != null) {
      _payoutAmountController.text =
          GamaeyaFormatHelper.formatInputAmount(monthly * months);
      if (_payoutError != null) {
        _payoutError = null;
      }
    } else {
      _payoutAmountController.text = '';
    }
    _isProgrammaticPayoutUpdate = false;
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 20, 12, 31),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.mainGreen,
              onPrimary: Colors.white,
              surface: AppColors.card,
              onSurface: AppColors.text,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _handleSave() async {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    setState(() {
      _nameError = null;
      _monthlyError = null;
      _monthsError = null;
      _turnError = null;
      _payoutError = null;
    });

    final sanitizedName = _nameController.text
        .replaceAll(RegExp(r'[\x00-\x1F\x7F-\x9F]'), '')
        .trim();
    if (sanitizedName.isEmpty) {
      setState(() {
        _nameError = l10n?.gamaeyaNameRequired ?? 'برجاء إدخال اسم الجمعية';
      });
      return;
    }

    final monthlyAmount =
        GamaeyaFormatHelper.parsePositiveDouble(_monthlyController.text);
    if (monthlyAmount == null || monthlyAmount <= 0) {
      setState(() {
        _monthlyError =
            l10n?.gamaeyaAmountInvalid ?? 'برجاء إدخال مبلغ صحيح أكبر من الصفر';
      });
      return;
    }

    final totalMonths =
        NumberFormatter.parsePositiveInteger(_totalMonthsController.text);
    if (totalMonths == null || totalMonths < 1) {
      setState(() {
        _monthsError =
            l10n?.gamaeyaMonthsInvalid ?? 'عدد الشهور يجب أن يكون ١ على الأقل';
      });
      return;
    }

    final payoutTurn =
        NumberFormatter.parsePositiveInteger(_payoutTurnController.text);
    if (payoutTurn == null || payoutTurn < 1 || payoutTurn > totalMonths) {
      final totalStr =
          GamaeyaFormatHelper.formatPlainInt(totalMonths, isArabic: isArabic);
      setState(() {
        _turnError = l10n?.gamaeyaPayoutTurnInvalid(totalStr) ??
            'دور القبض يجب أن يكون بين ١ و $totalStr';
      });
      return;
    }

    final payoutAmount =
        GamaeyaFormatHelper.parsePositiveDouble(_payoutAmountController.text);
    if (payoutAmount == null || payoutAmount <= 0) {
      setState(() {
        _payoutError =
            l10n?.gamaeyaAmountInvalid ?? 'برجاء إدخال مبلغ صحيح أكبر من الصفر';
      });
      return;
    }

    setState(() => _isSaving = true);

    try {
      if (_reminderEnabled) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final hasAsked =
              prefs.getBool('has_prompted_first_reminder_permission') ?? false;
          if (!hasAsked) {
            await prefs.setBool(
              'has_prompted_first_reminder_permission',
              true,
            );
            await NotificationService.instance.requestPermissions();
          }
        } catch (_) {}
      }

      final repo = ref.read(gamaeyaRepositoryProvider);
      if (_isEditing) {
        await repo.updateGamaeya(
          id: widget.gamaeyaToEdit!.id,
          name: sanitizedName,
          monthlyAmount: monthlyAmount,
          totalMonths: totalMonths,
          payoutTurn: payoutTurn,
          startDate: _startDate,
          payoutAmount: payoutAmount,
          reminderEnabled: _reminderEnabled,
          reminderOffsetDays: _reminderOffsetDays,
        );
      } else {
        await repo.addGamaeya(
          name: sanitizedName,
          monthlyAmount: monthlyAmount,
          totalMonths: totalMonths,
          payoutTurn: payoutTurn,
          startDate: _startDate,
          payoutAmount: payoutAmount,
          reminderEnabled: _reminderEnabled,
          reminderOffsetDays: _reminderOffsetDays,
        );
      }

      if (!mounted) return;
      setState(() => _isSaving = false);

      await ActionFeedbackDialog.show(
        context: context,
        type: _isEditing
            ? ActionFeedbackType.updated
            : ActionFeedbackType.added,
        title: _isEditing
            ? (l10n?.gamaeyaUpdatedSuccessTitle ?? 'تم تعديل الجمعية بنجاح')
            : (l10n?.gamaeyaSavedSuccessTitle ?? 'تم حفظ الجمعية بنجاح'),
        subtitle: _isEditing
            ? (l10n?.gamaeyaUpdatedSuccessSubtitle(sanitizedName) ??
                'تم تحديث بيانات $sanitizedName')
            : (l10n?.gamaeyaSavedSuccessSubtitle(sanitizedName) ??
                'تم إضافة $sanitizedName إلى قائمة الجمعيات'),
      );

      if (!mounted) return;
      final router = GoRouter.maybeOf(context);
      if (router != null && router.canPop()) {
        router.pop();
      } else if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      final String errText;
      if (e is ArgumentError) {
        errText = e.message.toString();
      } else if (e is GamaeyaEditLockedException) {
        errText = e.message;
      } else if (e is GamaeyaCancelledException) {
        errText = e.message;
      } else {
        errText = l10n?.gamaeyaSaveError ?? 'حدث خطأ أثناء الحفظ';
      }
      setState(() {
        _isSaving = false;
        _turnError = e is ArgumentError &&
                e.message.toString().contains('دور القبض')
            ? errText
            : null;
        if (_turnError == null) {
          _monthsError = errText;
        }
      });
    }
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: AppTheme.fontFamily,
        fontSize: 14.0,
        fontWeight: FontWeight.w500,
        color: AppColors.secondaryText,
      ),
    );
  }

  Widget _buildErrorText(String? error) {
    if (error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6.0),
      child: Text(
        error,
        style: const TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 12.0,
          color: Colors.red,
        ),
      ),
    );
  }

  Widget _buildInputBox({
    required TextEditingController controller,
    String? error,
    String? hintText,
    bool enabled = true,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    int? maxLength,
    ValueChanged<String>? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: enabled ? AppColors.card : AppColors.subtleBox,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(
          color: error != null
              ? Colors.red
              : (enabled ? AppColors.inputBorder : AppColors.subtleBorder),
          width: 1.0,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: TextField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        maxLength: maxLength,
        buildCounter: maxLength != null
            ? (_, {required currentLength, required isFocused, maxLength}) =>
                null
            : null,
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 17.0,
          fontWeight: FontWeight.w600,
          color: enabled ? AppColors.text : AppColors.secondaryText,
        ),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hintText,
          hintStyle: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 15.0,
            fontWeight: FontWeight.normal,
            color: AppColors.secondaryText.withValues(alpha: 0.6),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 14.0),
        ),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildLockNote(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: 16.0,
            color: AppColors.secondaryText,
          ),
          const SizedBox(width: 6.0),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 12.5,
                color: AppColors.secondaryText,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: Text(
          _isEditing
              ? (l10n?.gamaeyaEditTitle ?? 'تعديل الجمعية')
              : (l10n?.gamaeyaAddTitle ?? 'جمعية جديدة'),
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
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Name
              _buildLabel(l10n?.gamaeyaNameLabel ?? 'اسم الجمعية'),
              const SizedBox(height: 8.0),
              _buildInputBox(
                controller: _nameController,
                error: _nameError,
                enabled: !_isNameLocked,
                hintText: l10n?.gamaeyaNameHint ?? 'مثلاً: جمعية الشغل',
                maxLength: 50,
                onChanged: (_) {
                  if (_nameError != null) {
                    setState(() => _nameError = null);
                  }
                },
              ),
              _buildErrorText(_nameError),
              const SizedBox(height: 18.0),

              // 2. Monthly installment
              _buildLabel(l10n?.gamaeyaMonthlyAmountLabel ?? 'القسط الشهري'),
              const SizedBox(height: 8.0),
              _buildInputBox(
                controller: _monthlyController,
                error: _monthlyError,
                enabled: !_areScheduleFieldsLocked,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,،]')),
                  ThousandsSeparatorInputFormatter(allowDecimal: true),
                ],
                onChanged: (_) {
                  setState(() {
                    _monthlyError = null;
                    _syncAutoPayout();
                  });
                },
              ),
              _buildErrorText(_monthlyError),
              const SizedBox(height: 18.0),

              // 3. Total months
              _buildLabel(l10n?.gamaeyaTotalMonthsLabel ?? 'عدد الشهور'),
              const SizedBox(height: 8.0),
              _buildInputBox(
                controller: _totalMonthsController,
                error: _monthsError,
                enabled: !_areScheduleFieldsLocked,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩]')),
                ],
                onChanged: (_) {
                  setState(() {
                    _monthsError = null;
                    _syncAutoPayout();
                  });
                },
              ),
              _buildErrorText(_monthsError),
              const SizedBox(height: 18.0),

              // 4. My payout turn
              _buildLabel(l10n?.gamaeyaPayoutTurnLabel ?? 'دوري في القبض'),
              const SizedBox(height: 8.0),
              _buildInputBox(
                controller: _payoutTurnController,
                error: _turnError,
                enabled: !_isPayoutTurnLocked,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩]')),
                ],
                onChanged: (_) {
                  if (_turnError != null || true) {
                    setState(() => _turnError = null);
                  }
                },
              ),
              if (_hasReceivedPayout)
                _buildLockNote(
                  l10n?.gamaeyaPayoutReceivedTurnLockedNote ??
                      'القبض اتسجّل كدخل فعلي، فمينفعش تغيّر دوره.',
                ),
              _buildErrorText(_turnError),
              const SizedBox(height: 18.0),

              // 5. Start date
              _buildLabel(l10n?.gamaeyaStartDateLabel ?? 'تاريخ البداية'),
              const SizedBox(height: 8.0),
              GestureDetector(
                onTap: _areScheduleFieldsLocked ? null : _pickStartDate,
                child: Container(
                  decoration: BoxDecoration(
                    color: _areScheduleFieldsLocked
                        ? AppColors.subtleBox
                        : AppColors.card,
                    borderRadius: BorderRadius.circular(14.0),
                    border: Border.all(
                      color: _areScheduleFieldsLocked
                          ? AppColors.subtleBorder
                          : AppColors.inputBorder,
                      width: 1.0,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 16.0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_month_rounded,
                            size: 22.0,
                            color: _areScheduleFieldsLocked
                                ? AppColors.secondaryText
                                : AppColors.mainGreen,
                          ),
                          const SizedBox(width: 10.0),
                          Text(
                            GamaeyaFormatHelper.formatFullDate(
                              _startDate,
                              l10n,
                              isArabic: isArabic,
                            ),
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 16.0,
                              fontWeight: FontWeight.w600,
                              color: _areScheduleFieldsLocked
                                  ? AppColors.secondaryText
                                  : AppColors.text,
                            ),
                          ),
                        ],
                      ),
                      Icon(
                        _areScheduleFieldsLocked
                            ? Icons.lock_outline_rounded
                            : Icons.edit_calendar_outlined,
                        size: 20.0,
                        color: AppColors.secondaryText,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18.0),

              // 5b. Calculated End Date (from startDate + totalMonths)
              _buildLabel(l10n?.gamaeyaEndDateLabel ?? 'نهاية الجمعية'),
              const SizedBox(height: 8.0),
              Builder(
                builder: (context) {
                  final parsedMonths = NumberFormatter.parsePositiveInteger(
                    _totalMonthsController.text,
                  );
                  final String endText;
                  if (parsedMonths != null && parsedMonths >= 1) {
                    final totalIdx =
                        (_startDate.year * 12 + (_startDate.month - 1)) +
                            (parsedMonths - 1);
                    final endYear = totalIdx ~/ 12;
                    final endMonth = (totalIdx % 12) + 1;
                    endText = GamaeyaFormatHelper.formatMonthYear(
                      endYear,
                      endMonth,
                      l10n,
                      isArabic: isArabic,
                    );
                  } else {
                    endText = '—';
                  }
                  return Container(
                    decoration: BoxDecoration(
                      color: AppColors.subtleBox,
                      borderRadius: BorderRadius.circular(14.0),
                      border: Border.all(
                        color: AppColors.subtleBorder,
                        width: 1.0,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 16.0,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.event_note_rounded,
                          size: 22.0,
                          color: AppColors.secondaryText,
                        ),
                        const SizedBox(width: 10.0),
                        Text(
                          endText,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 16.0,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 18.0),

              // 6. Payout amount
              _buildLabel(l10n?.gamaeyaPayoutAmountLabel ?? 'مبلغ القبض'),
              const SizedBox(height: 8.0),
              _buildInputBox(
                controller: _payoutAmountController,
                error: _payoutError,
                enabled: !_areScheduleFieldsLocked,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,،]')),
                  ThousandsSeparatorInputFormatter(allowDecimal: true),
                ],
                onChanged: (_) {
                  if (!_isProgrammaticPayoutUpdate) {
                    _isPayoutManuallyEdited = true;
                  }
                  if (_payoutError != null) {
                    setState(() => _payoutError = null);
                  }
                },
              ),
              if (_hasPaidInstallments)
                _buildLockNote(
                  l10n?.gamaeyaPaidFieldsLockedNote ??
                      'اتقفلوا بعد ما دفعت أول قسط علشان حساباتك ماتتلخبطش.',
                ),
              _buildErrorText(_payoutError),
              const SizedBox(height: 18.0),

              // 7. Payout Reminder Card (matching Expected Income)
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
                                l10n?.gamaeyaRemindTitle ?? 'ذكّرني قبل القبض',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 16.0,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.text,
                                ),
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                l10n?.gamaeyaRemindSubtitle ??
                                    'تذكير قبل ميعاد قبض الجمعية، تقدر تقفله',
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
                          onChanged: _isPayoutTurnLocked
                              ? null
                              : (val) {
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
                            child: _ReminderPillChip(
                              label: l10n?.expectedIncomeOffsetOnDay ??
                                  'يوم الميعاد',
                              selected: _reminderOffsetDays == 0,
                              onTap: _isPayoutTurnLocked
                                  ? () {}
                                  : () => setState(() {
                                        _reminderOffsetDays = 0;
                                      }),
                            ),
                          ),
                          const SizedBox(width: 8.0),
                          Expanded(
                            child: _ReminderPillChip(
                              label: l10n?.expectedIncomeOffsetOneDay ??
                                  'قبلها بيوم',
                              selected: _reminderOffsetDays == 1,
                              onTap: _isPayoutTurnLocked
                                  ? () {}
                                  : () => setState(() {
                                        _reminderOffsetDays = 1;
                                      }),
                            ),
                          ),
                          const SizedBox(width: 8.0),
                          Expanded(
                            child: _ReminderPillChip(
                              label: l10n?.expectedIncomeOffsetThreeDays ??
                                  'قبلها بـ ٣ أيام',
                              selected: _reminderOffsetDays == 3,
                              onTap: _isPayoutTurnLocked
                                  ? () {}
                                  : () => setState(() {
                                        _reminderOffsetDays = 3;
                                      }),
                            ),
                          ),
                        ],
                      ),
                      Builder(
                        builder: (context) {
                          final parsedTurn = NumberFormatter.parsePositiveInteger(
                            _payoutTurnController.text,
                          );
                          final parsedMonths =
                              NumberFormatter.parsePositiveInteger(
                            _totalMonthsController.text,
                          );
                          if (parsedTurn == null ||
                              parsedTurn < 1 ||
                              (parsedMonths != null &&
                                  parsedTurn > parsedMonths)) {
                            return const SizedBox.shrink();
                          }
                          final dueDate = GamaeyaNotificationCalculator
                              .calculatePayoutDueDate(
                            startDate: _startDate,
                            payoutTurn: parsedTurn,
                          );
                          final formattedDate =
                              GamaeyaFormatHelper.formatFullDate(
                            dueDate,
                            l10n,
                            isArabic: isArabic,
                          );
                          return Padding(
                            padding: const EdgeInsets.only(top: 12.0),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12.0,
                                vertical: 10.0,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.lightGreen,
                                borderRadius: BorderRadius.circular(12.0),
                              ),
                              child: Text(
                                l10n?.gamaeyaPayoutDateSummary(formattedDate) ??
                                    'ميعاد القبض المتوقع: $formattedDate',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.darkGreen,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24.0),

              SizedBox(
                height: 52.0,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4A7C59),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.0),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20.0,
                          height: 20.0,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.0,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          l10n?.save ?? 'حفظ',
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 17.0,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16.0),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReminderPillChip extends StatelessWidget {
  const _ReminderPillChip({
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
          constraints: const BoxConstraints(minHeight: 42.0),
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22.0),
            border: Border.all(
              color: selected ? AppColors.mainGreen : AppColors.subtleBorder,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 13.0,
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              color: selected ? AppColors.darkGreen : AppColors.secondaryText,
            ),
          ),
        ),
      ),
    );
  }
}
