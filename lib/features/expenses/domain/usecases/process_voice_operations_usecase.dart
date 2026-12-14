import '../../../../core/utils/category_matcher.dart';
import '../../../gamaeya/domain/exceptions/gamaeya_exceptions.dart';
import '../../../gamaeya/domain/models/gamaeya_item.dart';
import '../../../gamaeya/domain/repositories/gamaeya_repository.dart';
import '../models/category_item.dart';
import '../models/parsed_expense.dart';
import '../repositories/expense_repository.dart';
import 'add_category_usecase.dart';
import 'add_expense_usecase.dart';

class VoiceOperationsResult {
  final List<int> insertedTransactionIds;
  final List<ParsedExpense> savedOperations;
  final List<String> messages;
  final bool hasAmbiguousGamaeyaWithoutUi;
  final bool hasCancelledChooser;
  final bool hasGamaeyaInstallmentSaved;

  const VoiceOperationsResult({
    this.insertedTransactionIds = const [],
    this.savedOperations = const [],
    this.messages = const [],
    this.hasAmbiguousGamaeyaWithoutUi = false,
    this.hasCancelledChooser = false,
    this.hasGamaeyaInstallmentSaved = false,
  });
}

/// Shared pure-Dart use case for processing and persisting voice-parsed operations
/// across all entry points (in-app mic, review sheet, and home-screen widget).
///
/// Restricts voice creation strictly to:
/// - normal expense
/// - normal income
/// - gamaeya installment linked to a specific active gamaeya
class ProcessVoiceOperationsUseCase {
  ProcessVoiceOperationsUseCase({
    required this.expenseRepository,
    required this.addExpenseUseCase,
    required this.addCategoryUseCase,
    required this.gamaeyaRepository,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ExpenseRepository expenseRepository;
  final AddExpenseUseCase addExpenseUseCase;
  final AddCategoryUseCase addCategoryUseCase;
  final GamaeyaRepository gamaeyaRepository;
  final DateTime Function() _clock;

  static const String debtUnsupportedMessage =
      'الديون بتتسجّل من شاشة الديون علشان تحدد الشخص وميعاد السداد.';
  static const String goalUnsupportedMessage =
      'الأهداف بتتسجّل من شاشة الأهداف.';
  static const String subscriptionUnsupportedMessage =
      'الاشتراكات والمواعيد بتتسجّل من تاب المواعيد.';
  static const String expectedIncomeUnsupportedMessage =
      'الدخل المتوقع بيتسجّل من تاب المواعيد ← دخل متوقع.';
  static const String otherUnsupportedMessage =
      'مقدرتش أسجّل ده بالصوت. سجّله يدوي.';
  static const String noActiveGamaeyaMessage =
      'مفيش جمعية متسجّلة. اعمل جمعية من شاشة الجمعيات الأول.';
  static const String ambiguousGamaeyaWidgetMessage =
      'عندك أكتر من جمعية شغالة. افتح التطبيق وسجّل القسط تاني علشان تختار الجمعية.';

  static String? unsupportedMessageForKind(ParsedOperationKind kind) {
    switch (kind) {
      case ParsedOperationKind.debt:
        return debtUnsupportedMessage;
      case ParsedOperationKind.goal:
        return goalUnsupportedMessage;
      case ParsedOperationKind.subscription:
        return subscriptionUnsupportedMessage;
      case ParsedOperationKind.expectedIncome:
        return expectedIncomeUnsupportedMessage;
      case ParsedOperationKind.other:
        return otherUnsupportedMessage;
      case ParsedOperationKind.expense:
      case ParsedOperationKind.income:
      case ParsedOperationKind.gamaeyaInstallment:
        return null;
    }
  }

  static ParsedExpense normalizePaidSubscription(ParsedExpense op) {
    if (op.effectiveKind != ParsedOperationKind.subscription) return op;
    if (op.amount == null || op.amount! <= 0) return op;

    final rawText = (op.sourceText != null && op.sourceText!.trim().isNotEmpty)
        ? op.sourceText!
        : op.description;
    final norm = CategoryMatcher.normalize(rawText);

    const reminderHints = [
      'فكرني',
      'ذكرني',
      'تذكير',
      'نبهني',
      'تنبيه',
      'ميعاد',
      'موعد',
      'جدول',
      'لسه هدفع',
      'عايز اعمل اشتراك',
    ];
    if (reminderHints.any(norm.contains)) {
      return op;
    }

    const paidHints = [
      'دفعت',
      'صرفت',
      'جددت',
      'اشتريت',
      'شحنت',
      'سددت',
      'حاسبت',
      'اتدفع',
      'اتصرف',
    ];
    if (!paidHints.any(norm.contains)) {
      return op;
    }

    final resolvedCategory =
        (op.category.trim().isEmpty || op.category.trim() == 'أخرى')
            ? 'اشتراكات'
            : op.category;
    return op.copyWith(
      kind: ParsedOperationKind.expense,
      category: resolvedCategory,
    );
  }

  Future<VoiceOperationsResult> call({
    required List<ParsedExpense> operations,
    required List<CategoryItem> categories,
    Future<GamaeyaItem?> Function(List<GamaeyaItem> activeGamaeyas)?
        chooseGamaeya,
  }) async {
    final now = _clock().toUtc();
    final currentCategories = List<CategoryItem>.from(categories);
    final insertedIds = <int>[];
    final savedOps = <ParsedExpense>[];
    final messages = <String>[];
    bool hasAmbiguousGamaeyaWithoutUi = false;
    bool hasCancelledChooser = false;
    bool hasGamaeyaInstallmentSaved = false;

    for (final rawOp in operations) {
      final op = normalizePaidSubscription(rawOp);
      final kind = op.effectiveKind;

      // 1. Unsupported kinds: save nothing and report exact Arabic message.
      final unsupportedMsg = unsupportedMessageForKind(kind);
      if (unsupportedMsg != null) {
        if (!messages.contains(unsupportedMsg)) {
          messages.add(unsupportedMsg);
        }
        continue;
      }

      // 2. Gamaeya installment: resolve active gamaeya and save via GamaeyaRepository.
      if (kind == ParsedOperationKind.gamaeyaInstallment) {
        final allGamaeyas = await gamaeyaRepository.getGamaeyas();
        final activeGamaeyas = allGamaeyas
            .where((g) => !g.isCancelled && !g.isCompleted)
            .toList();

        if (activeGamaeyas.isEmpty) {
          if (!messages.contains(noActiveGamaeyaMessage)) {
            messages.add(noActiveGamaeyaMessage);
          }
          continue;
        }

        GamaeyaItem? chosenGamaeya;
        if (activeGamaeyas.length == 1) {
          chosenGamaeya = activeGamaeyas.first;
        } else {
          final rawName = op.gamaeyaName?.trim() ?? '';
          if (rawName.isNotEmpty) {
            final normTarget = CategoryMatcher.normalize(rawName);
            final matches = activeGamaeyas
                .where((g) => CategoryMatcher.normalize(g.name) == normTarget)
                .toList();
            if (matches.length == 1) {
              chosenGamaeya = matches.first;
            }
          }

          if (chosenGamaeya == null) {
            if (chooseGamaeya != null) {
              chosenGamaeya = await chooseGamaeya(activeGamaeyas);
              if (chosenGamaeya == null) {
                hasCancelledChooser = true;
                continue;
              }
            } else {
              hasAmbiguousGamaeyaWithoutUi = true;
              if (!messages.contains(ambiguousGamaeyaWidgetMessage)) {
                messages.add(ambiguousGamaeyaWidgetMessage);
              }
              continue;
            }
          }
        }

        try {
          final result = await gamaeyaRepository.recordInstallmentExpense(
            gamaeyaId: chosenGamaeya.id,
            amountInPiastres: (op.amount != null && op.amount! > 0)
                ? op.amountInPiastres
                : null,
            paidAt: now,
            source: 'voice',
            note: op.note,
            foreignAmount: op.foreignAmount,
            foreignCurrency: op.foreignCurrency,
          );
          insertedIds.add(result.transactionId);
          savedOps.add(op);
          hasGamaeyaInstallmentSaved = true;
        } on NoAvailableGamaeyaException catch (e) {
          messages.add(e.message);
        } on GamaeyaSelectionRequiredException catch (e) {
          messages.add(e.message);
        } on GamaeyaAmountMismatchException catch (e) {
          messages.add(e.message);
        } on DuplicateGamaeyaPaymentException catch (e) {
          messages.add(e.message);
        } on GamaeyaCancelledException catch (e) {
          messages.add(e.message);
        } on GamaeyaAlreadyPaidThisMonthException catch (e) {
          messages.add(e.message);
        } on GamaeyaInstallmentNotDueYetException catch (e) {
          messages.add(e.message);
        } on ArgumentError catch (e) {
          messages.add(e.message?.toString() ?? 'تعذر تسجيل قسط الجمعية');
        }
        continue;
      }

      // Require positive amount for normal expense and income.
      if (op.amount == null || op.amount! <= 0) continue;

      // 3. Normal income: save via ExpenseRepository with kind = 'income'.
      if (kind == ParsedOperationKind.income) {
        final fallbackCategory = currentCategories
                .where(
                  (c) =>
                      CategoryMatcher.normalize(c.name) ==
                      CategoryMatcher.normalize('أخرى'),
                )
                .firstOrNull ??
            currentCategories.firstOrNull;
        final categoryId = fallbackCategory?.id ?? 1;
        final desc = op.description.trim().isNotEmpty
            ? op.description.trim()
            : 'دخل';

        final id = await expenseRepository.addTransaction(
          amount: op.amountInPiastres,
          description: desc,
          categoryId: categoryId,
          kind: 'income',
          source: 'voice',
          note: op.note,
          foreignAmount: op.foreignAmount,
          foreignCurrency: op.foreignCurrency,
          createdAt: now,
        );
        insertedIds.add(id);
        savedOps.add(op);
        continue;
      }

      // 4. Normal expense: match/create category and save via AddExpenseUseCase.
      CategoryItem matchedCategory = CategoryMatcher.matchItem(
        categoryName: op.category,
        categories: currentCategories,
      );

      if (op.isNewCategory) {
        final propName = op.newCategoryProposal?.name ?? op.category;
        final propIcon = op.newCategoryProposal?.icon ?? 'label';
        final propColor = op.newCategoryProposal?.color ?? '#2ECC71';

        final existingCat = currentCategories
            .where(
              (c) =>
                  CategoryMatcher.normalize(c.name) ==
                  CategoryMatcher.normalize(propName),
            )
            .firstOrNull;

        if (existingCat != null) {
          matchedCategory = existingCat;
        } else {
          try {
            final newId = await addCategoryUseCase(
              name: propName,
              icon: propIcon,
              color: propColor,
              createdByAi: true,
            );
            matchedCategory = CategoryItem(
              id: newId,
              name: propName,
              icon: propIcon,
              color: propColor,
              createdByAi: true,
            );
            currentCategories.add(matchedCategory);
          } catch (_) {}
        }
      }

      // Safety guard: never allow an unlinked expense in category "جمعيات".
      if (CategoryMatcher.normalize(matchedCategory.name) ==
          CategoryMatcher.normalize('جمعيات')) {
        continue;
      }

      final id = await addExpenseUseCase(
        amountInPiastres: op.amountInPiastres,
        description: op.description,
        categoryId: matchedCategory.id,
        source: 'voice',
        note: op.note,
        foreignAmount: op.foreignAmount,
        foreignCurrency: op.foreignCurrency,
        createdAt: now,
      );
      insertedIds.add(id);
      savedOps.add(op);
    }

    return VoiceOperationsResult(
      insertedTransactionIds: insertedIds,
      savedOperations: savedOps,
      messages: messages,
      hasAmbiguousGamaeyaWithoutUi: hasAmbiguousGamaeyaWithoutUi,
      hasCancelledChooser: hasCancelledChooser,
      hasGamaeyaInstallmentSaved: hasGamaeyaInstallmentSaved,
    );
  }
}
