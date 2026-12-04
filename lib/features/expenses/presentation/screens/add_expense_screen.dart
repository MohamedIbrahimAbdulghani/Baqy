import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/arabic_date_helper.dart';
import '../../../../core/utils/cairo_time_helper.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../core/widgets/insufficient_balance_dialog.dart';
import '../../../../core/widgets/smooth_confirm_dialog.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../backup/presentation/controllers/backup_sync_controller.dart';
import '../../../backup/presentation/providers/backup_providers.dart';
import '../../../gamaeya/domain/exceptions/gamaeya_exceptions.dart';
import '../../../gamaeya/domain/models/gamaeya_item.dart';
import '../../../gamaeya/presentation/providers/gamaeya_providers.dart';
import '../../../gamaeya/presentation/utils/gamaeya_format_helper.dart';
import '../../domain/models/category_item.dart';
import '../providers/expense_providers.dart';
import '../widgets/category_chip.dart';
import '../widgets/dashed_chip.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  BackupSyncController? _syncController;

  int? _selectedCategoryId;
  int? _selectedGamaeyaId;
  bool _isEditMode = false;
  String? _amountError;
  String? _gamaeyaError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _syncController = ref.read(backupSyncControllerProvider);
    _syncController?.setExpenseScreenOpen(true);
    _nameController = TextEditingController();
    _amountController = TextEditingController();
  }

  @override
  void dispose() {
    _syncController?.setExpenseScreenOpen(false);
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  String _sanitizeName(String input) {
    final sanitized = input.replaceAll(RegExp(r'[\x00-\x1F\x7F-\x9F]'), '').trim();
    if (sanitized.length > 60) {
      return sanitized.substring(0, 60);
    }
    return sanitized;
  }

  Future<void> _handleSave(List<CategoryItem> categories) async {
    if (categories.isEmpty) return;

    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final selectedCategory = categories.firstWhere(
      (c) => c.id == _selectedCategoryId,
      orElse: () => categories.first,
    );
    final isGamaeyaCategory = selectedCategory.name.trim() == 'جمعيات';

    final int amountInPiastres;
    if (isGamaeyaCategory) {
      final parsedDouble =
          GamaeyaFormatHelper.parsePositiveDouble(_amountController.text);
      if (parsedDouble == null ||
          parsedDouble <= 0 ||
          parsedDouble > 100000000) {
        setState(() {
          _amountError = l10n?.gamaeyaAmountInvalid ??
              'برجاء إدخال مبلغ صحيح أكبر من الصفر وحتى 100,000,000';
        });
        return;
      }
      amountInPiastres = (parsedDouble * 100).round();
    } else {
      final amountParsed =
          NumberFormatter.parsePositiveInteger(_amountController.text);
      if (amountParsed == null || amountParsed <= 0 || amountParsed > 100000000) {
        setState(() {
          _amountError = 'برجاء إدخال مبلغ صحيح أكبر من الصفر وحتى 100,000,000';
        });
        return;
      }
      amountInPiastres = amountParsed * 100;
    }

    int? chosenGamaeyaId;
    if (isGamaeyaCategory) {
      final gamaeyaRepo = ref.read(gamaeyaRepositoryProvider);
      final allGamaeyas = await gamaeyaRepo.getGamaeyas();
      final available = allGamaeyas
          .where((g) => !g.isCompleted && !g.isCancelled)
          .toList();

      if (available.isEmpty) {
        if (mounted) {
          setState(() {
            _gamaeyaError = l10n?.gamaeyaNoneAvailable ?? 'مفيش جمعيات متاحة';
          });
        }
        return;
      }

      final GamaeyaItem targetGamaeya;
      if (available.length == 1) {
        targetGamaeya = available.first;
      } else {
        final selected =
            available.where((g) => g.id == _selectedGamaeyaId).firstOrNull;
        if (selected == null) {
          if (mounted) {
            setState(() {
              _gamaeyaError =
                  l10n?.gamaeyaSelectionRequiredError ?? 'من فضلك اختر الجمعية';
            });
          }
          return;
        }
        targetGamaeya = selected;
      }

      final expectedPiastres = (targetGamaeya.monthlyAmount * 100).round();
      if (amountInPiastres != expectedPiastres) {
        final expectedStr = GamaeyaFormatHelper.formatAmount(
          targetGamaeya.monthlyAmount,
          isArabic: isArabic,
        );
        final enteredStr = GamaeyaFormatHelper.formatAmount(
          amountInPiastres / 100.0,
          isArabic: isArabic,
        );
        if (mounted) {
          setState(() {
            _amountError = l10n?.gamaeyaAmountMismatchError(
                  expectedStr,
                  enteredStr,
                ) ??
                'قسط الجمعية $expectedStr جنيه، ومينفعش تسجّل $enteredStr';
          });
        }
        return;
      }

      final payments = await gamaeyaRepo.getPaymentsForGamaeya(targetGamaeya.id);
      final nowCairo = CairoTimeHelper.toCairo(ref.read(gamaeyaClockProvider)());

      final paidSet = payments.map((p) => p.monthNumber).toSet();
      int nextMonth = 1;
      for (int m = 1; m <= targetGamaeya.totalMonths; m++) {
        if (!paidSet.contains(m)) {
          nextMonth = m;
          break;
        }
      }

      if (!targetGamaeya.isInstallmentDue(nextMonth, nowCairo: nowCairo)) {
        final dueMy = targetGamaeya.monthYearForTurn(nextMonth);
        final dueText = GamaeyaFormatHelper.formatMonthYear(
          dueMy.year,
          dueMy.month,
          l10n,
          isArabic: isArabic,
        );
        if (mounted) {
          setState(() {
            _gamaeyaError = l10n?.gamaeyaInstallmentNotDueYetError(dueText) ??
                'لا يمكنك دفع قسط شهر $dueText قبل ما يبدأ';
          });
        }
        return;
      }

      if (!mounted) return;

      final nowMonthYm = ArabicDateHelper.formatYearMonthKey(
        nowCairo.year,
        nowCairo.month,
      );
      final monthRemaining =
          await ref.read(getMonthRemainingUseCaseProvider)(nowMonthYm);
      if (!mounted) return;
      if (amountInPiastres > monthRemaining.remaining) {
        await InsufficientBalanceDialog.show(
          context: context,
          requestedPiastres: amountInPiastres,
          availablePiastres: monthRemaining.remaining,
          isGamaeya: true,
        );
        return;
      }

      final monthStr =
          GamaeyaFormatHelper.formatPlainInt(nextMonth, isArabic: isArabic);
      final amountStr = GamaeyaFormatHelper.formatAmount(
        targetGamaeya.monthlyAmount,
        isArabic: isArabic,
      );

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

      if (confirmed != true || !mounted) return;
      chosenGamaeyaId = targetGamaeya.id;
    } else {
      final nowCairo = CairoTimeHelper.toCairo(ref.read(gamaeyaClockProvider)());
      final targetYm = ArabicDateHelper.formatYearMonthKey(
        nowCairo.year,
        nowCairo.month,
      );
      final monthRemaining =
          await ref.read(getMonthRemainingUseCaseProvider)(targetYm);
      if (!mounted) return;
      if (amountInPiastres > monthRemaining.remaining) {
        await InsufficientBalanceDialog.show(
          context: context,
          requestedPiastres: amountInPiastres,
          availablePiastres: monthRemaining.remaining,
        );
        return;
      }
    }

    final rawName = _nameController.text;
    final sanitizedName = _sanitizeName(rawName);

    // If name is empty, description is the category name
    final finalDescription =
        sanitizedName.isEmpty ? selectedCategory.name : sanitizedName;

    setState(() {
      _amountError = null;
      _gamaeyaError = null;
      _isSaving = true;
    });

    try {
      await ref.read(addExpenseUseCaseProvider)(
        amountInPiastres: amountInPiastres,
        description: finalDescription,
        categoryId: selectedCategory.id,
        createdAt: ref.read(gamaeyaClockProvider)().toUtc(),
        gamaeyaId: chosenGamaeyaId,
      );

      // Invalidate Home queries so ring and last expenses update immediately
      ref.invalidate(currentMonthRemainingProvider);
      ref.invalidate(recentTransactionsProvider);
      ref.invalidate(yearsWithDataProvider);
      final currentYm = ref.read(selectedYearMonthProvider);
      final (year, _) = ArabicDateHelper.parseYearMonthKey(currentYm);
      ref.invalidate(monthsWithDataProvider(year));
      if (isGamaeyaCategory) {
        ref.invalidate(gamaeyasStreamProvider);
      }
      ref.read(backupSyncControllerProvider)?.flush();

      if (mounted) {
        context.pop();
      }
    } on NoAvailableGamaeyaException catch (e) {
      if (mounted) {
        setState(() {
          _gamaeyaError = e.message;
          _isSaving = false;
        });
      }
    } on GamaeyaSelectionRequiredException catch (e) {
      if (mounted) {
        setState(() {
          _gamaeyaError = e.message;
          _isSaving = false;
        });
      }
    } on GamaeyaAmountMismatchException catch (e) {
      if (mounted) {
        setState(() {
          _amountError = e.message;
          _isSaving = false;
        });
      }
    } on DuplicateGamaeyaPaymentException catch (e) {
      if (mounted) {
        setState(() {
          _gamaeyaError = e.message;
          _isSaving = false;
        });
      }
    } on GamaeyaCancelledException catch (e) {
      if (mounted) {
        setState(() {
          _gamaeyaError = e.message;
          _isSaving = false;
        });
      }
    } on GamaeyaInstallmentNotDueYetException catch (e) {
      if (mounted) {
        final dueText = GamaeyaFormatHelper.formatMonthYear(
          e.year,
          e.month,
          l10n,
          isArabic: isArabic,
        );
        setState(() {
          _gamaeyaError = l10n?.gamaeyaInstallmentNotDueYetError(dueText) ??
              'لا يمكنك دفع قسط شهر $dueText قبل ما يبدأ';
          _isSaving = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _amountError = 'حدث خطأ أثناء الحفظ';
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _openCreateCategory() async {
    final newCategoryId = await context.push<int?>('/category-form');
    if (newCategoryId != null && mounted) {
      setState(() {
        _selectedCategoryId = newCategoryId;
        _isEditMode = false;
      });
    }
  }

  Future<void> _openEditCategory(CategoryItem category) async {
    final editedId = await context.push<int?>(
      '/category-form',
      extra: category,
    );
    if (editedId != null && mounted) {
      setState(() {
        _selectedCategoryId = editedId;
        _isEditMode = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Bar with back arrow and title "مصروف جديد"
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => context.pop(),
                      borderRadius: BorderRadius.circular(8.0),
                      child: Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 22.0,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    Text(
                      'مصروف جديد',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 22.0,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12.0),

              // Form fields
              Expanded(
                child: categoriesAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.mainGreen),
                  ),
                  error: (error, _) => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'تعذر تحميل التصنيفات',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            color: Colors.red,
                          ),
                        ),
                        const SizedBox(height: 8.0),
                        TextButton.icon(
                          onPressed: () => ref.invalidate(categoriesProvider),
                          icon: const Icon(Icons.refresh, color: AppColors.mainGreen),
                          label: const Text(
                            'إعادة المحاولة',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              color: AppColors.mainGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  data: (categories) {
                    // Default to first category if not selected or invalid
                    if (_selectedCategoryId == null ||
                        !categories.any((c) => c.id == _selectedCategoryId)) {
                      if (categories.isNotEmpty) {
                        _selectedCategoryId = categories.first.id;
                      }
                    }

                    final l10n = AppLocalizations.of(context);
                    final isArabic =
                        Localizations.localeOf(context).languageCode == 'ar';
                    final activeCategory = categories
                        .where((c) => c.id == _selectedCategoryId)
                        .firstOrNull;
                    final isGamaeyaSelected =
                        activeCategory?.name.trim() == 'جمعيات';
                    final availableGamaeyasAsync = isGamaeyaSelected
                        ? ref.watch(availableGamaeyasProvider)
                        : null;

                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Field 1: Label "الاسم"
                          Text(
                            'الاسم',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 14.0,
                              fontWeight: FontWeight.w500,
                              color: AppColors.secondaryText,
                            ),
                          ),
                          const SizedBox(height: 8.0),

                          // Text input for name
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              borderRadius: BorderRadius.circular(16.0),
                              border: Border.all(
                                color: AppColors.dividers,
                                width: 1.0,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 16.0),
                            child: TextField(
                              controller: _nameController,
                              maxLength: 60,
                              buildCounter: (
                                _, {
                                required currentLength,
                                required isFocused,
                                maxLength,
                              }) =>
                                  null,
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 18.0,
                                fontWeight: FontWeight.w600,
                                color: AppColors.text,
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                              ),
                            ),
                          ),

                          const SizedBox(height: 24.0),

                          // Field 2: Label "المبلغ"
                          Text(
                            'المبلغ',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 14.0,
                              fontWeight: FontWeight.w500,
                              color: AppColors.secondaryText,
                            ),
                          ),
                          const SizedBox(height: 8.0),

                          // Text input for amount
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              borderRadius: BorderRadius.circular(16.0),
                              border: Border.all(
                                color: _amountError != null
                                    ? Colors.red
                                    : AppColors.dividers,
                                width: 1.0,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 16.0),
                            child: TextField(
                              controller: _amountController,
                              keyboardType: isGamaeyaSelected
                                  ? const TextInputType.numberWithOptions(
                                      decimal: true,
                                    )
                                  : TextInputType.number,
                              inputFormatters: isGamaeyaSelected
                                  ? [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9٠-٩.,،]'),
                                      ),
                                      ThousandsSeparatorInputFormatter(
                                        allowDecimal: true,
                                      ),
                                    ]
                                  : [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9٠-٩,،]'),
                                      ),
                                      ThousandsSeparatorInputFormatter(),
                                    ],
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 18.0,
                                fontWeight: FontWeight.w600,
                                color: AppColors.text,
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                              ),
                              onChanged: (_) {
                                if (_amountError != null) {
                                  setState(() => _amountError = null);
                                }
                              },
                            ),
                          ),

                          if (_amountError != null) ...[
                            const SizedBox(height: 6.0),
                            Text(
                              _amountError!,
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 12.0,
                                color: Colors.red,
                              ),
                            ),
                          ],

                          const SizedBox(height: 28.0),

                          // Section Header: "النوع" on right, "تعديل" link on left
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'النوع',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 14.0,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _isEditMode = !_isEditMode;
                                  });
                                },
                                child: Text(
                                  _isEditMode ? 'إلغاء' : 'تعديل',
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 14.0,
                                    fontWeight: FontWeight.w600,
                                    color: _isEditMode
                                        ? Colors.red
                                        : AppColors.mainGreen,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12.0),

                          // Category Chips & "+ نوع جديد"
                          Wrap(
                            spacing: 8.0,
                            runSpacing: 10.0,
                            children: [
                              ...categories.map((cat) {
                                final isSelected = _selectedCategoryId == cat.id;

                                return CategoryChip(
                                  category: cat,
                                  isSelected: isSelected,
                                  isEditMode: _isEditMode,
                                  onTap: () {
                                    if (_isEditMode) {
                                      if (!cat.isDefault) {
                                        _openEditCategory(cat);
                                      }
                                    } else {
                                      final nextIsGamaeya =
                                          cat.name.trim() == 'جمعيات';
                                      if (_amountController.text.isNotEmpty) {
                                        final formatter =
                                            ThousandsSeparatorInputFormatter(
                                          allowDecimal: nextIsGamaeya,
                                        );
                                        _amountController.value =
                                            formatter.formatEditUpdate(
                                          _amountController.value,
                                          _amountController.value,
                                        );
                                      }
                                      setState(() {
                                        _selectedCategoryId = cat.id;
                                        _selectedGamaeyaId = null;
                                        _gamaeyaError = null;
                                        _amountError = null;
                                      });
                                    }
                                  },
                                );
                              }),

                              // "+ نوع جديد" chip
                              DashedChip(
                                onTap: _openCreateCategory,
                              ),
                            ],
                          ),

                          if (isGamaeyaSelected &&
                              availableGamaeyasAsync != null) ...[
                            const SizedBox(height: 16.0),
                            availableGamaeyasAsync.when(
                              loading: () => const LinearProgressIndicator(
                                color: AppColors.mainGreen,
                              ),
                              error: (_, _) => const SizedBox.shrink(),
                              data: (available) {
                                if (available.isEmpty) {
                                  return Container(
                                    padding: const EdgeInsets.all(14.0),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(14.0),
                                      border: Border.all(
                                        color: Colors.red.withValues(alpha: 0.3),
                                      ),
                                    ),
                                    child: Text(
                                      l10n?.gamaeyaNoneAvailable ??
                                          'مفيش جمعيات متاحة',
                                      style: const TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.red,
                                      ),
                                    ),
                                  );
                                }
                                if (available.length == 1) {
                                  if (_gamaeyaError == null) {
                                    return const SizedBox.shrink();
                                  }
                                  return Container(
                                    padding: const EdgeInsets.all(14.0),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(14.0),
                                      border: Border.all(
                                        color: Colors.red.withValues(alpha: 0.3),
                                      ),
                                    ),
                                    child: Text(
                                      _gamaeyaError!,
                                      style: const TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.red,
                                      ),
                                    ),
                                  );
                                }

                                final dropdownValue = available.any(
                                  (g) => g.id == _selectedGamaeyaId,
                                )
                                    ? _selectedGamaeyaId
                                    : null;

                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    DropdownButtonFormField<int>(
                                      initialValue: dropdownValue,
                                      decoration: InputDecoration(
                                        labelText: l10n?.gamaeyaSelectLabel ??
                                            'اختر الجمعية',
                                        labelStyle: const TextStyle(
                                          fontFamily: AppTheme.fontFamily,
                                        ),
                                        filled: true,
                                        fillColor: AppColors.card,
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(14.0),
                                          borderSide: BorderSide(
                                            color: _gamaeyaError != null
                                                ? Colors.red
                                                : AppColors.dividers,
                                          ),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(14.0),
                                          borderSide: BorderSide(
                                            color: _gamaeyaError != null
                                                ? Colors.red
                                                : AppColors.dividers,
                                          ),
                                        ),
                                      ),
                                      items: available.map((g) {
                                        final amountText =
                                            GamaeyaFormatHelper.formatAmount(
                                          g.monthlyAmount,
                                          isArabic: isArabic,
                                        );
                                        return DropdownMenuItem<int>(
                                          value: g.id,
                                          child: Text(
                                            '${g.name} ($amountText ${l10n?.currencyEgp ?? 'جنيه'})',
                                            style: const TextStyle(
                                              fontFamily: AppTheme.fontFamily,
                                              fontSize: 14.0,
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: (val) {
                                        setState(() {
                                          _selectedGamaeyaId = val;
                                          _gamaeyaError = null;
                                        });
                                      },
                                    ),
                                    if (_gamaeyaError != null) ...[
                                      const SizedBox(height: 6.0),
                                      Text(
                                        _gamaeyaError!,
                                        style: const TextStyle(
                                          fontFamily: AppTheme.fontFamily,
                                          fontSize: 12.0,
                                          color: Colors.red,
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                              },
                            ),
                          ],

                          const SizedBox(height: 32.0),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // Button "حفظ"
              Padding(
                padding: const EdgeInsets.fromLTRB(20.0, 8.0, 20.0, 20.0),
                child: SizedBox(
                  height: 54.0,
                  child: ElevatedButton(
                    onPressed: _isSaving
                        ? null
                        : () {
                            categoriesAsync.whenData((categories) {
                              _handleSave(categories);
                            });
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.mainGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16.0),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 24.0,
                            height: 24.0,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'حفظ',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 18.0,
                              fontWeight: FontWeight.w700,
                            ),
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

