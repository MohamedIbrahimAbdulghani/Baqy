import '../../../../core/utils/cairo_time_helper.dart';
import '../models/month_export_data.dart';
import '../repositories/expense_repository.dart';
import '../utils/gamaeya_month_netting_helper.dart';

class BuildMonthExportDataUseCase {
  final ExpenseRepository _repository;

  const BuildMonthExportDataUseCase(this._repository);

  Future<MonthExportData?> call({
    required String yearMonth,
    required String Function(DateTime) formatDayName,
    required String Function(DateTime) formatTime,
    required String typeExpenseLabel,
    required String typeIncomeLabel,
    required String typeSavingLabel,
    required String monthTitle,
    String? categoryIncomeLabel,
  }) async {
    // 1. Fetch MonthRemaining
    final remaining = await _repository.getRemainingOfMonth(yearMonth);

    // 2. Fetch category totals (filtered to active > 0)
    final catTotals = await _repository.getTotalsPerCategoryPerMonth(yearMonth);
    final validCatTotals =
        catTotals.where((c) => c.totalAmount > 0 && c.transactionCount > 0).toList();

    // 3. Fetch all transactions (ordered oldest first)
    final transactions = await _repository.getAllTransactionsForMonth(yearMonth);

    // 4. Fetch individual debt movements for the month
    final debtMovements = await _repository.getDebtMovementsForMonth(yearMonth);

    if (transactions.isEmpty &&
        !remaining.hasDebtMovement &&
        debtMovements.isEmpty) {
      return null;
    }

    final totalExpensesPiastres =
        validCatTotals.fold<int>(0, (sum, c) => sum + c.totalAmount);

    final gamaeyaInstallmentsPiastres = transactions
        .where((tx) =>
            tx.kind == 'expense' && tx.category?.name.trim() == 'جمعيات')
        .fold<int>(0, (sum, tx) => sum + tx.amount);
    final gamaeyaRefundsPiastres = transactions
        .where((tx) => tx.kind == 'income' && tx.isGamaeyaRefund)
        .fold<int>(0, (sum, tx) => sum + tx.amount);
    final appliedGamaeyaRefund =
        GamaeyaMonthNettingHelper.computeAppliedRefundPiastres(
      gamaeyaInstallmentsPiastres: gamaeyaInstallmentsPiastres,
      gamaeyaRefundsPiastres: gamaeyaRefundsPiastres,
    );

    // Map categories with percentage
    final categories = validCatTotals.map((cat) {
      final double pct = totalExpensesPiastres > 0
          ? (cat.totalAmount * 100.0) / totalExpensesPiastres
          : 0.0;
      return MonthExportCategory(
        categoryId: cat.category.id,
        name: cat.category.name,
        colorHex: cat.category.color,
        totalAmount: cat.totalAmount,
        transactionCount: cat.transactionCount,
        percentage: double.parse(pct.toStringAsFixed(1)),
      );
    }).toList();

    // Map daily expenses (only expense operations, grouped by day)
    final Map<int, int> daySums = {};
    final Map<int, DateTime> dayDates = {};

    for (final tx in transactions) {
      if (tx.kind == 'expense') {
        final cairo = CairoTimeHelper.toCairo(tx.createdAt);
        daySums[cairo.day] = (daySums[cairo.day] ?? 0) + tx.amount;
        dayDates[cairo.day] = DateTime(cairo.year, cairo.month, cairo.day);
      }
    }

    final sortedDays = daySums.keys.toList()..sort();
    final dailyExpenses = sortedDays.map((d) {
      final date = dayDates[d]!;
      return MonthExportDay(
        date: date,
        dayNumber: d,
        dayName: formatDayName(date),
        totalAmount: daySums[d]!,
      );
    }).toList();

    // Map transactions
    final exportTransactions = transactions.map((tx) {
      final cairo = CairoTimeHelper.toCairo(tx.createdAt);
      final cairoWall = DateTime(
        cairo.year,
        cairo.month,
        cairo.day,
        cairo.hour,
        cairo.minute,
        cairo.second,
      );
      final dateText =
          '${cairo.year}-${cairo.month.toString().padLeft(2, '0')}-${cairo.day.toString().padLeft(2, '0')}';
      final typeText = tx.kind == 'income'
          ? typeIncomeLabel
          : (tx.kind == 'saving' ? typeSavingLabel : typeExpenseLabel);

      return MonthExportTransaction(
        id: tx.id,
        createdAt: tx.createdAt,
        dateText: dateText,
        dayName: formatDayName(cairoWall),
        timeText: formatTime(cairoWall),
        categoryName: tx.kind == 'income'
            ? (categoryIncomeLabel ?? typeIncomeLabel)
            : (tx.category?.name ?? (tx.kind == 'saving' ? 'تحويش' : 'أخرى')),
        categoryColorHex: tx.category?.color ?? '#4E8B7A',
        description: tx.description,
        note: tx.note,
        kind: tx.kind,
        typeText: typeText,
        amount: tx.amount,
      );
    }).toList();

    return MonthExportData(
      yearMonth: yearMonth,
      monthTitle: monthTitle,
      budget: remaining.budget,
      income: remaining.income,
      monthMoney: remaining.monthMoney,
      expenses: remaining.expenses,
      remaining: remaining.remaining,
      debtLent: remaining.debtLent,
      debtBorrowed: remaining.debtBorrowed,
      debtRepaidByMe: remaining.debtRepaidByMe,
      debtReceivedBack: remaining.debtReceivedBack,
      appliedGamaeyaRefund: appliedGamaeyaRefund,
      operationsCount: transactions.length,
      createdAt: DateTime.now(),
      categories: categories,
      dailyExpenses: dailyExpenses,
      transactions: exportTransactions,
      debtMovements: debtMovements,
    );
  }
}
