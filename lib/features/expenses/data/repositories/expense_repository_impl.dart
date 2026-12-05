import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/cairo_time_helper.dart';
import '../../../../core/utils/goal_icon_helper.dart';
import '../../../gamaeya/data/repositories/gamaeya_repository_impl.dart';
import '../../../gamaeya/domain/exceptions/gamaeya_exceptions.dart';
import '../../domain/models/category_item.dart';
import '../../domain/models/category_total.dart';
import '../../domain/models/day_transactions.dart';
import '../../domain/models/month_export_data.dart';
import '../../domain/models/month_remaining.dart';
import '../../domain/models/transaction_item.dart';
import '../../domain/repositories/expense_repository.dart';
import '../../domain/utils/gamaeya_month_netting_helper.dart';

class ExpenseRepositoryImpl implements ExpenseRepository {
  ExpenseRepositoryImpl(this._db) : _gamaeyaRepo = GamaeyaRepositoryImpl(_db);

  final AppDatabase _db;
  final GamaeyaRepositoryImpl _gamaeyaRepo;

  static final RegExp _yearMonthRegex = RegExp(r'^\d{4}-(0[1-9]|1[0-2])$');

  (DateTime, DateTime) _getMonthRange(String yearMonth) {
    return CairoTimeHelper.monthRangeUtc(yearMonth);
  }

  (DateTime, DateTime) _getDayRange(DateTime day) {
    if (day.isUtc) {
      return (
        DateTime.utc(day.year, day.month, day.day),
        DateTime.utc(day.year, day.month, day.day + 1),
      );
    }
    final localStart = DateTime(day.year, day.month, day.day);
    final localEnd = DateTime(day.year, day.month, day.day + 1);
    return (localStart.toUtc(), localEnd.toUtc());
  }

  CategoryItem _mapCategoryRow(CategoryData cat) {
    return CategoryItem(
      id: cat.id,
      name: cat.name,
      icon: cat.icon,
      color: cat.colorHex,
      isDefault: cat.isDefault,
      isArchived: cat.isArchived,
      sortOrder: cat.sortOrder,
      createdByAi: cat.createdByAi,
      createdAt: cat.createdAt,
    );
  }

  List<CategoryTotal> _mapCategoryTotalRows(
    List<TypedResult> rows,
    Expression<int> totalAmountExp,
    Expression<int> countExp,
  ) {
    return rows.map((row) {
      final cat = row.readTable(_db.categories);
      final total = row.read(totalAmountExp) ?? 0;
      final count = row.read(countExp) ?? 0;
      return CategoryTotal(
        category: _mapCategoryRow(cat),
        totalAmount: total,
        transactionCount: count,
      );
    }).toList();
  }

  TransactionItem _mapTransactionRow(TypedResult row) {
    final tx = row.readTable(_db.transactions);
    final cat = row.readTableOrNull(_db.categories);
    final gamaeyaPayment = row.readTableOrNull(_db.gamaeyaPayments);
    final gamaeyaPayout = row.readTableOrNull(_db.gamaeyas);
    final gamaeyaRefund = row.readTableOrNull(_db.gamaeyaRefunds);
    return TransactionItem(
      id: tx.id,
      amount: tx.amount,
      description: tx.description,
      categoryId: tx.categoryId,
      kind: tx.kind,
      source: tx.source,
      note: tx.note,
      foreignAmount: tx.foreignAmount,
      foreignCurrency: tx.foreignCurrency,
      createdAt: tx.createdAt.toUtc(),
      category: cat == null ? null : _mapCategoryRow(cat),
      isGamaeyaLinked: gamaeyaPayment != null,
      isGamaeyaPayoutLinked: gamaeyaPayout != null,
      isGamaeyaRefundLinked: gamaeyaRefund != null,
    );
  }

  JoinedSelectStatement _monthCategoryTotalsQuery(
    String yearMonth,
    Expression<int> totalAmountExp,
    Expression<int> countExp,
  ) {
    final (start, end) = _getMonthRange(yearMonth);
    return _db.select(_db.transactions).join([
      innerJoin(
        _db.categories,
        _db.categories.id.equalsExp(_db.transactions.categoryId),
      ),
    ])
      ..where(_db.transactions.kind.equals('expense'))
      ..where(_db.transactions.source.equals('debt').not())
      ..where(
        _db.transactions.createdAt.isBiggerOrEqualValue(start) &
            _db.transactions.createdAt.isSmallerThanValue(end),
      )
      ..addColumns([totalAmountExp, countExp])
      ..groupBy([
        _db.categories.id,
        _db.categories.name,
        _db.categories.icon,
        _db.categories.colorHex,
        _db.categories.isDefault,
      ])
      ..orderBy([OrderingTerm.desc(totalAmountExp)]);
  }

  Future<int> _getGamaeyaRefundsForRange(DateTime start, DateTime end) async {
    final row = await _db.customSelect(
      'SELECT COALESCE(SUM(t.amount), 0) AS total '
      'FROM transactions t '
      'INNER JOIN gamaeya_refunds r ON r.transaction_id = t.id '
      'WHERE t.kind = ?1 AND t.source != ?2 AND t.created_at >= ?3 AND t.created_at < ?4',
      variables: [
        Variable<String>('income'),
        Variable<String>('debt'),
        Variable<DateTime>(start),
        Variable<DateTime>(end),
      ],
    ).getSingle();
    return row.read<int>('total');
  }

  @override
  Future<List<CategoryTotal>> getTotalsPerCategoryPerMonth(String yearMonth) async {
    final totalAmountExp = _db.transactions.amount.sum();
    final countExp = _db.transactions.id.count();
    final query = _monthCategoryTotalsQuery(yearMonth, totalAmountExp, countExp);
    final rows = await query.get();
    final results = _mapCategoryTotalRows(rows, totalAmountExp, countExp);
    final (start, end) = _getMonthRange(yearMonth);

    final gamaeyaIndex =
        results.indexWhere((item) => item.category.name.trim() == 'جمعيات');
    if (gamaeyaIndex >= 0) {
      final refundsPiastres = await _getGamaeyaRefundsForRange(start, end);
      final current = results[gamaeyaIndex];
      final applied = GamaeyaMonthNettingHelper.computeAppliedRefundPiastres(
        gamaeyaInstallmentsPiastres: current.totalAmount,
        gamaeyaRefundsPiastres: refundsPiastres,
      );
      if (applied > 0) {
        results[gamaeyaIndex] = CategoryTotal(
          category: current.category,
          totalAmount: current.totalAmount - applied,
          transactionCount: current.transactionCount,
        );
      }
    }

    results.retainWhere((item) => item.totalAmount > 0 && item.transactionCount > 0);

    // Goal savings as virtual category "تحويش" with goal's icon (shown only if net saved > 0)
    final savingsQuery = _db.select(_db.goalSavings).join([
      innerJoin(_db.goals, _db.goals.id.equalsExp(_db.goalSavings.goalId)),
    ])
      ..where(_db.goalSavings.savedAt.isBiggerOrEqualValue(start) &
          _db.goalSavings.savedAt.isSmallerThanValue(end))
      ..orderBy([OrderingTerm.desc(_db.goalSavings.savedAt)]);
    final savingsJoinedRows = await savingsQuery.get();

    if (savingsJoinedRows.isNotEmpty) {
      final netSavings = savingsJoinedRows.fold<int>(
        0,
        (sum, r) => sum + r.readTable(_db.goalSavings).amount,
      );
      if (netSavings > 0) {
        final firstGoal = savingsJoinedRows.first.readTable(_db.goals);
        final goalIconKey =
            (firstGoal.icon != null && firstGoal.icon!.isNotEmpty)
                ? firstGoal.icon!
                : GoalIconHelper.resolveIconKeyFromName(firstGoal.name);

        results.add(
          CategoryTotal(
            category: CategoryItem(
              id: CategoryItem.virtualSavings.id,
              name: 'تحويش',
              icon: goalIconKey,
              color: CategoryItem.virtualSavings.color,
            ),
            totalAmount: netSavings,
            transactionCount: savingsJoinedRows.length,
          ),
        );
      }
    } else {
      final savingsRows = await (_db.select(_db.goalSavings)
            ..where((s) =>
                s.savedAt.isBiggerOrEqualValue(start) &
                s.savedAt.isSmallerThanValue(end)))
          .get();
      final netSavings = savingsRows.fold<int>(0, (sum, s) => sum + s.amount);
      if (netSavings > 0) {
        results.add(
          CategoryTotal(
            category: CategoryItem.virtualSavings,
            totalAmount: netSavings,
            transactionCount: savingsRows.length,
          ),
        );
      }
    }

    return results;
  }

  @override
  Stream<List<CategoryTotal>> watchTotalsPerCategoryPerMonth(String yearMonth) {
    return _db
        .customSelect(
          'SELECT 1',
          readsFrom: {
            _db.transactions,
            _db.categories,
            _db.goalSavings,
            _db.goals,
            _db.gamaeyaRefunds,
          },
        )
        .watch()
        .asyncMap((_) => getTotalsPerCategoryPerMonth(yearMonth));
  }

  JoinedSelectStatement _dayCategoryTotalsQuery(
    DateTime day,
    Expression<int> totalAmountExp,
    Expression<int> countExp,
  ) {
    final (start, end) = _getDayRange(day);
    return _db.select(_db.transactions).join([
      innerJoin(
        _db.categories,
        _db.categories.id.equalsExp(_db.transactions.categoryId),
      ),
    ])
      ..where(_db.transactions.kind.equals('expense'))
      ..where(_db.transactions.source.equals('debt').not())
      ..where(
        _db.transactions.createdAt.isBiggerOrEqualValue(start) &
            _db.transactions.createdAt.isSmallerThanValue(end),
      )
      ..addColumns([totalAmountExp, countExp])
      ..groupBy([
        _db.categories.id,
        _db.categories.name,
        _db.categories.icon,
        _db.categories.colorHex,
        _db.categories.isDefault,
      ])
      ..orderBy([OrderingTerm.asc(_db.categories.id)]);
  }

  /// Encodes a goal ID into a distinct negative virtual category ID (e.g. goal 1 -> -1001, goal 2 -> -1002).
  /// This prevents collisions with `CategoryItem.virtualSavings.id` (-1).
  static int goalToVirtualCategoryId(int goalId) => -(1000 + goalId);

  /// Decodes a goal ID from a virtual category ID.
  /// Returns null if categoryId is `CategoryItem.virtualSavings.id` (-1) or not a goal category.
  static int? virtualCategoryIdToGoalId(int categoryId) {
    if (categoryId <= -1000) {
      return -categoryId - 1000;
    }
    if (categoryId < -1) {
      return -categoryId;
    }
    return null;
  }

  @override
  Future<List<CategoryTotal>> getCategoryTotalsForDay(DateTime day) async {
    final totalAmountExp = _db.transactions.amount.sum();
    final countExp = _db.transactions.id.count();
    final query = _dayCategoryTotalsQuery(day, totalAmountExp, countExp);
    final rows = await query.get();
    final results = _mapCategoryTotalRows(rows, totalAmountExp, countExp);
    results.retainWhere((item) => item.totalAmount > 0 && item.transactionCount > 0);

    // Goal savings on this day (net of savings and withdrawals, grouped by goal)
    final (start, end) = _getDayRange(day);
    final savingsQuery = _db.select(_db.goalSavings).join([
      innerJoin(_db.goals, _db.goals.id.equalsExp(_db.goalSavings.goalId)),
    ])
      ..where(_db.goalSavings.savedAt.isBiggerOrEqualValue(start) &
          _db.goalSavings.savedAt.isSmallerThanValue(end));
    final savingsJoinedRows = await savingsQuery.get();

    if (savingsJoinedRows.isNotEmpty) {
      final Map<int, List<TypedResult>> groupedByGoal = {};
      for (final row in savingsJoinedRows) {
        final saving = row.readTable(_db.goalSavings);
        groupedByGoal.putIfAbsent(saving.goalId, () => []).add(row);
      }

      for (final entry in groupedByGoal.entries) {
        final rowsForGoal = entry.value;
        final firstGoal = rowsForGoal.first.readTable(_db.goals);
        final netGoalSavings = rowsForGoal.fold<int>(
          0,
          (sum, r) => sum + r.readTable(_db.goalSavings).amount,
        );
        if (netGoalSavings > 0) {
          final goalIconKey =
              (firstGoal.icon != null && firstGoal.icon!.isNotEmpty)
                  ? firstGoal.icon!
                  : GoalIconHelper.resolveIconKeyFromName(firstGoal.name);

          results.add(
            CategoryTotal(
              category: CategoryItem(
                id: goalToVirtualCategoryId(firstGoal.id),
                name: firstGoal.name,
                icon: goalIconKey,
                color: CategoryItem.virtualSavings.color,
              ),
              totalAmount: netGoalSavings,
              transactionCount: rowsForGoal.length,
            ),
          );
        }
      }
    }

    return results;
  }

  @override
  Stream<List<CategoryTotal>> watchCategoryTotalsForDay(DateTime day) {
    return _db
        .customSelect(
          'SELECT 1',
          readsFrom: {_db.transactions, _db.categories, _db.goalSavings},
        )
        .watch()
        .asyncMap((_) => getCategoryTotalsForDay(day));
  }

  JoinedSelectStatement _categoryTransactionsForDayQuery(
    int categoryId,
    DateTime day,
  ) {
    final (start, end) = _getDayRange(day);
    return _db.select(_db.transactions).join([
      leftOuterJoin(
        _db.categories,
        _db.categories.id.equalsExp(_db.transactions.categoryId),
      ),
      leftOuterJoin(
        _db.gamaeyaPayments,
        _db.gamaeyaPayments.transactionId.equalsExp(_db.transactions.id),
      ),
      leftOuterJoin(
        _db.gamaeyas,
        _db.gamaeyas.payoutTransactionId.equalsExp(_db.transactions.id),
      ),
      leftOuterJoin(
        _db.gamaeyaRefunds,
        _db.gamaeyaRefunds.transactionId.equalsExp(_db.transactions.id),
      ),
    ])
      ..where(_db.transactions.kind.equals('expense'))
      ..where(_db.transactions.source.equals('debt').not())
      ..where(_db.transactions.categoryId.equals(categoryId))
      ..where(
        _db.transactions.createdAt.isBiggerOrEqualValue(start) &
            _db.transactions.createdAt.isSmallerThanValue(end),
      )
      ..orderBy([OrderingTerm.desc(_db.transactions.createdAt)]);
  }

  @override
  Future<List<TransactionItem>> getCategoryTransactionsForDay({
    required int categoryId,
    required DateTime day,
  }) async {
    if (categoryId < 0 || categoryId == CategoryItem.virtualSavings.id) {
      final (start, end) = _getDayRange(day);
      final query = _db.select(_db.goalSavings).join([
        innerJoin(_db.goals, _db.goals.id.equalsExp(_db.goalSavings.goalId)),
      ])
        ..where(_db.goalSavings.savedAt.isBiggerOrEqualValue(start) &
            _db.goalSavings.savedAt.isSmallerThanValue(end));
      final goalId = virtualCategoryIdToGoalId(categoryId);
      if (goalId != null) {
        query.where(_db.goals.id.equals(goalId));
      }
      query.orderBy([OrderingTerm.desc(_db.goalSavings.savedAt)]);
      final rows = await query.get();
      return rows.map((row) {
        final saving = row.readTable(_db.goalSavings);
        final goal = row.readTable(_db.goals);
        final goalIconKey =
            (goal.icon != null && goal.icon!.isNotEmpty)
                ? goal.icon!
                : GoalIconHelper.resolveIconKeyFromName(goal.name);
        return TransactionItem(
          id: -saving.id,
          amount: saving.amount,
          description: goal.name,
          categoryId: categoryId,
          kind: 'saving',
          source: 'goal',
          note: saving.amount < 0 ? 'سحب من الهدف' : null,
          createdAt: saving.savedAt,
          category: CategoryItem(
            id: categoryId,
            name: goal.name,
            icon: goalIconKey,
            color: CategoryItem.virtualSavings.color,
          ),
        );
      }).toList();
    }
    final query = _categoryTransactionsForDayQuery(categoryId, day);
    final rows = await query.get();
    return rows.map(_mapTransactionRow).toList();
  }

  @override
  Stream<List<TransactionItem>> watchCategoryTransactionsForDay({
    required int categoryId,
    required DateTime day,
  }) {
    if (categoryId < 0 || categoryId == CategoryItem.virtualSavings.id) {
      return _db
          .customSelect(
            'SELECT 1',
            readsFrom: {_db.goalSavings, _db.goals},
          )
          .watch()
          .asyncMap((_) => getCategoryTransactionsForDay(
                categoryId: categoryId,
                day: day,
              ));
    }
    final query = _categoryTransactionsForDayQuery(categoryId, day);
    return query.watch().map((rows) => rows.map(_mapTransactionRow).toList());
  }

  JoinedSelectStatement _categoryTransactionsForMonthQuery(
    int categoryId,
    String yearMonth,
  ) {
    final (start, end) = _getMonthRange(yearMonth);
    return _db.select(_db.transactions).join([
      leftOuterJoin(
        _db.categories,
        _db.categories.id.equalsExp(_db.transactions.categoryId),
      ),
      leftOuterJoin(
        _db.gamaeyaPayments,
        _db.gamaeyaPayments.transactionId.equalsExp(_db.transactions.id),
      ),
      leftOuterJoin(
        _db.gamaeyas,
        _db.gamaeyas.payoutTransactionId.equalsExp(_db.transactions.id),
      ),
      leftOuterJoin(
        _db.gamaeyaRefunds,
        _db.gamaeyaRefunds.transactionId.equalsExp(_db.transactions.id),
      ),
    ])
      ..where(_db.transactions.kind.equals('expense'))
      ..where(_db.transactions.source.equals('debt').not())
      ..where(_db.transactions.categoryId.equals(categoryId))
      ..where(
        _db.transactions.createdAt.isBiggerOrEqualValue(start) &
            _db.transactions.createdAt.isSmallerThanValue(end),
      )
      ..orderBy([OrderingTerm.desc(_db.transactions.createdAt)]);
  }

  @override
  Future<List<TransactionItem>> getCategoryTransactionsForMonth({
    required int categoryId,
    required String yearMonth,
  }) async {
    if (categoryId < 0 || categoryId == CategoryItem.virtualSavings.id) {
      final (start, end) = _getMonthRange(yearMonth);
      final query = _db.select(_db.goalSavings).join([
        innerJoin(_db.goals, _db.goals.id.equalsExp(_db.goalSavings.goalId)),
      ])
        ..where(_db.goalSavings.savedAt.isBiggerOrEqualValue(start) &
            _db.goalSavings.savedAt.isSmallerThanValue(end));
      final goalId = virtualCategoryIdToGoalId(categoryId);
      if (goalId != null) {
        query.where(_db.goals.id.equals(goalId));
      }
      query.orderBy([OrderingTerm.desc(_db.goalSavings.savedAt)]);
      final rows = await query.get();
      return rows.map((row) {
        final saving = row.readTable(_db.goalSavings);
        final goal = row.readTable(_db.goals);
        final goalIconKey =
            (goal.icon != null && goal.icon!.isNotEmpty)
                ? goal.icon!
                : GoalIconHelper.resolveIconKeyFromName(goal.name);
        return TransactionItem(
          id: -saving.id,
          amount: saving.amount,
          description: goal.name,
          categoryId: categoryId,
          kind: 'saving',
          source: 'goal',
          note: saving.amount < 0 ? 'سحب من الهدف' : null,
          createdAt: saving.savedAt,
          category: CategoryItem(
            id: categoryId,
            name: goal.name,
            icon: goalIconKey,
            color: CategoryItem.virtualSavings.color,
          ),
        );
      }).toList();
    }
    final query = _categoryTransactionsForMonthQuery(categoryId, yearMonth);
    final rows = await query.get();
    return rows.map(_mapTransactionRow).toList();
  }

  @override
  Stream<List<TransactionItem>> watchCategoryTransactionsForMonth({
    required int categoryId,
    required String yearMonth,
  }) {
    if (categoryId < 0 || categoryId == CategoryItem.virtualSavings.id) {
      return _db
          .customSelect(
            'SELECT 1',
            readsFrom: {_db.goalSavings, _db.goals},
          )
          .watch()
          .asyncMap((_) => getCategoryTransactionsForMonth(
                categoryId: categoryId,
                yearMonth: yearMonth,
              ));
    }
    final query = _categoryTransactionsForMonthQuery(categoryId, yearMonth);
    return query.watch().map((rows) => rows.map(_mapTransactionRow).toList());
  }

  @override
  Future<bool> hasExpensesBefore(DateTime day) async {
    final (start, _) = _getDayRange(day);
    final query = _db.selectOnly(_db.transactions)
      ..addColumns([_db.transactions.id])
      ..where(_db.transactions.kind.equals('expense'))
      ..where(_db.transactions.source.equals('debt').not())
      ..where(_db.transactions.createdAt.isSmallerThanValue(start))
      ..limit(1);

    final rows = await query.get();
    return rows.isNotEmpty;
  }

  @override
  Stream<bool> watchHasExpensesBefore(DateTime day) {
    final (start, _) = _getDayRange(day);
    final query = _db.selectOnly(_db.transactions)
      ..addColumns([_db.transactions.id])
      ..where(_db.transactions.kind.equals('expense'))
      ..where(_db.transactions.source.equals('debt').not())
      ..where(_db.transactions.createdAt.isSmallerThanValue(start))
      ..limit(1);

    return query.watch().map((rows) => rows.isNotEmpty);
  }

  @override
  Future<DateTime?> getLatestExpenseDayForMonth(String yearMonth) async {
    final (start, end) = _getMonthRange(yearMonth);
    final query = _db.selectOnly(_db.transactions)
      ..addColumns([_db.transactions.createdAt])
      ..where(_db.transactions.kind.equals('expense'))
      ..where(_db.transactions.source.equals('debt').not())
      ..where(
        _db.transactions.createdAt.isBiggerOrEqualValue(start) &
            _db.transactions.createdAt.isSmallerThanValue(end),
      )
      ..orderBy([OrderingTerm.desc(_db.transactions.createdAt)])
      ..limit(1);

    final rows = await query.get();
    if (rows.isEmpty) return null;
    final dt = rows.first.read(_db.transactions.createdAt);
    if (dt == null) return null;
    final cairo = CairoTimeHelper.toCairo(dt);
    return DateTime(cairo.year, cairo.month, cairo.day);
  }

  @override
  Stream<DateTime?> watchLatestExpenseDayForMonth(String yearMonth) {
    final (start, end) = _getMonthRange(yearMonth);
    final query = _db.selectOnly(_db.transactions)
      ..addColumns([_db.transactions.createdAt])
      ..where(_db.transactions.kind.equals('expense'))
      ..where(_db.transactions.source.equals('debt').not())
      ..where(
        _db.transactions.createdAt.isBiggerOrEqualValue(start) &
            _db.transactions.createdAt.isSmallerThanValue(end),
      )
      ..orderBy([OrderingTerm.desc(_db.transactions.createdAt)])
      ..limit(1);

    return query.watchSingleOrNull().map((row) {
      if (row == null) return null;
      final dt = row.read(_db.transactions.createdAt);
      if (dt == null) return null;
      final cairo = CairoTimeHelper.toCairo(dt);
      return DateTime(cairo.year, cairo.month, cairo.day);
    });
  }

  @override
  Future<List<TransactionItem>> getAllTransactionsForMonth(String yearMonth) async {
    final (start, end) = _getMonthRange(yearMonth);

    // 1. Regular transactions (excluding source='debt')
    final query = _db.select(_db.transactions).join([
      leftOuterJoin(
        _db.categories,
        _db.categories.id.equalsExp(_db.transactions.categoryId),
      ),
      leftOuterJoin(
        _db.gamaeyaPayments,
        _db.gamaeyaPayments.transactionId.equalsExp(_db.transactions.id),
      ),
      leftOuterJoin(
        _db.gamaeyas,
        _db.gamaeyas.payoutTransactionId.equalsExp(_db.transactions.id),
      ),
      leftOuterJoin(
        _db.gamaeyaRefunds,
        _db.gamaeyaRefunds.transactionId.equalsExp(_db.transactions.id),
      ),
    ])
      ..where(_db.transactions.source.equals('debt').not())
      ..where(
        _db.transactions.createdAt.isBiggerOrEqualValue(start) &
            _db.transactions.createdAt.isSmallerThanValue(end),
      )
      ..orderBy([OrderingTerm.asc(_db.transactions.createdAt)]);

    final rows = await query.get();
    final txList = rows.map(_mapTransactionRow).toList();

    // 2. Goal savings in the month
    final savingsQuery = _db.select(_db.goalSavings).join([
      innerJoin(_db.goals, _db.goals.id.equalsExp(_db.goalSavings.goalId)),
    ])
      ..where(_db.goalSavings.savedAt.isBiggerOrEqualValue(start) &
          _db.goalSavings.savedAt.isSmallerThanValue(end))
      ..orderBy([OrderingTerm.asc(_db.goalSavings.savedAt)]);

    final savingsRows = await savingsQuery.get();
    final savingsList = savingsRows.map((row) {
      final saving = row.readTable(_db.goalSavings);
      final goal = row.readTable(_db.goals);
      final goalIconKey = (goal.icon != null && goal.icon!.isNotEmpty)
          ? goal.icon!
          : GoalIconHelper.resolveIconKeyFromName(goal.name);
      return TransactionItem(
        id: -saving.id,
        amount: saving.amount,
        description: goal.name,
        categoryId: CategoryItem.virtualSavings.id,
        kind: 'saving',
        source: 'goal',
        note: saving.amount < 0 ? 'سحب من الهدف' : null,
        createdAt: saving.savedAt,
        category: CategoryItem(
          id: CategoryItem.virtualSavings.id,
          name: 'تحويش',
          icon: goalIconKey,
          color: CategoryItem.virtualSavings.color,
        ),
      );
    }).toList();

    // 3. Merge and sort oldest first (newest last)
    final combined = [...txList, ...savingsList]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    return combined;
  }

  @override
  Future<List<MonthExportDebtMovement>> getDebtMovementsForMonth(
    String yearMonth,
  ) async {
    final (start, end) = _getMonthRange(yearMonth);
    final movements = <MonthExportDebtMovement>[];

    // 1. Debt creations (سلّفت / استلفت -> debt creation date)
    final debtRows = await (_db.select(_db.debts)
          ..where((d) =>
              d.createdAt.isBiggerOrEqualValue(start) &
              d.createdAt.isSmallerThanValue(end)))
        .get();

    for (final d in debtRows) {
      final isOwe = d.direction == 'owe';
      final utcDate = d.createdAt.toUtc();
      movements.add(
        MonthExportDebtMovement(
          date: utcDate,
          dateText: CairoTimeHelper.formatCairoDate(utcDate),
          kind: isOwe ? 'debt_borrowed' : 'debt_lent',
          personName: d.personName,
          signedAmount: isOwe ? d.totalAmount : -d.totalAmount,
        ),
      );
    }

    // 2. Debt payments (سدّدت / اتسدّد لي -> payment date paid_at)
    final paymentRows = await (_db.select(_db.debtPayments).join([
          innerJoin(_db.debts, _db.debts.id.equalsExp(_db.debtPayments.debtId)),
        ])
          ..where(_db.debtPayments.paidAt.isBiggerOrEqualValue(start) &
              _db.debtPayments.paidAt.isSmallerThanValue(end)))
        .get();

    for (final row in paymentRows) {
      final payment = row.readTable(_db.debtPayments);
      final debt = row.readTable(_db.debts);
      final isOwe = debt.direction == 'owe';
      final utcPaidAt = payment.paidAt.toUtc();
      movements.add(
        MonthExportDebtMovement(
          date: utcPaidAt,
          dateText: CairoTimeHelper.formatCairoDate(utcPaidAt),
          kind: isOwe ? 'debt_repaid' : 'debt_received',
          personName: debt.personName,
          signedAmount: isOwe ? -payment.amount : payment.amount,
        ),
      );
    }

    movements.sort((a, b) => a.date.compareTo(b.date));
    return movements;
  }

  @override
  Future<List<TransactionItem>> getLast3Transactions() async {
    final now = CairoTimeHelper.nowInCairo();
    final ym =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';
    return getLastTransactionsForMonth(ym, limit: 3);
  }

  JoinedSelectStatement _lastTransactionsForMonthQuery(
    String yearMonth,
    int limit,
  ) {
    final (start, end) = _getMonthRange(yearMonth);
    return _db.select(_db.transactions).join([
      leftOuterJoin(
        _db.categories,
        _db.categories.id.equalsExp(_db.transactions.categoryId),
      ),
      leftOuterJoin(
        _db.gamaeyaPayments,
        _db.gamaeyaPayments.transactionId.equalsExp(_db.transactions.id),
      ),
      leftOuterJoin(
        _db.gamaeyas,
        _db.gamaeyas.payoutTransactionId.equalsExp(_db.transactions.id),
      ),
      leftOuterJoin(
        _db.gamaeyaRefunds,
        _db.gamaeyaRefunds.transactionId.equalsExp(_db.transactions.id),
      ),
    ])
      ..where(_db.transactions.source.equals('debt').not())
      ..where(
        _db.transactions.createdAt.isBiggerOrEqualValue(start) &
            _db.transactions.createdAt.isSmallerThanValue(end),
      )
      ..orderBy([
        OrderingTerm.desc(_db.transactions.createdAt),
        OrderingTerm.desc(_db.transactions.id),
      ])
      ..limit(limit);
  }

  @override
  Future<List<TransactionItem>> getLastTransactionsForMonth(
    String yearMonth, {
    int limit = 3,
  }) async {
    final (start, end) = _getMonthRange(yearMonth);

    // 1. Regular transactions (excluding source='debt')
    final query = _lastTransactionsForMonthQuery(yearMonth, limit);
    final rows = await query.get();
    final txList = rows.map(_mapTransactionRow).toList();

    // 2. Goal savings in the month
    final savingsQuery = _db.select(_db.goalSavings).join([
      innerJoin(_db.goals, _db.goals.id.equalsExp(_db.goalSavings.goalId)),
    ])
      ..where(_db.goalSavings.savedAt.isBiggerOrEqualValue(start) &
          _db.goalSavings.savedAt.isSmallerThanValue(end))
      ..orderBy([
        OrderingTerm.desc(_db.goalSavings.savedAt),
        OrderingTerm.desc(_db.goalSavings.id),
      ])
      ..limit(limit);

    final savingsRows = await savingsQuery.get();
    final savingsList = savingsRows.map((row) {
      final saving = row.readTable(_db.goalSavings);
      final goal = row.readTable(_db.goals);
      final goalIconKey = (goal.icon != null && goal.icon!.isNotEmpty)
          ? goal.icon!
          : GoalIconHelper.resolveIconKeyFromName(goal.name);
      return TransactionItem(
        id: -saving.id,
        amount: saving.amount,
        description: goal.name,
        categoryId: CategoryItem.virtualSavings.id,
        kind: 'saving',
        source: 'goal',
        note: saving.amount < 0 ? 'سحب من الهدف' : null,
        createdAt: saving.savedAt.toUtc(),
        category: CategoryItem(
          id: CategoryItem.virtualSavings.id,
          name: 'تحويش',
          icon: goalIconKey,
          color: CategoryItem.virtualSavings.color,
        ),
      );
    }).toList();

    // 3. Debt creations in the month (borrowed / lent)
    final debtsQuery = _db.select(_db.debts)
      ..where((d) =>
          d.createdAt.isBiggerOrEqualValue(start) &
          d.createdAt.isSmallerThanValue(end))
      ..orderBy([
        (d) => OrderingTerm.desc(d.createdAt),
        (d) => OrderingTerm.desc(d.id),
      ])
      ..limit(limit);

    final debtRows = await debtsQuery.get();
    final debtCreationList = debtRows.map((d) {
      final isOwe = d.direction == 'owe';
      return TransactionItem(
        id: -1000000 - d.id,
        amount: d.totalAmount,
        description: d.personName,
        categoryId: -2,
        kind: isOwe ? 'debt_borrowed' : 'debt_lent',
        source: 'debt',
        createdAt: d.createdAt.toUtc(),
      );
    }).toList();

    // 4. Debt payments in the month (repaid by me / received back)
    final debtPaymentsQuery = _db.select(_db.debtPayments).join([
      innerJoin(_db.debts, _db.debts.id.equalsExp(_db.debtPayments.debtId)),
    ])
      ..where(_db.debtPayments.paidAt.isBiggerOrEqualValue(start) &
          _db.debtPayments.paidAt.isSmallerThanValue(end))
      ..orderBy([
        OrderingTerm.desc(_db.debtPayments.paidAt),
        OrderingTerm.desc(_db.debtPayments.id),
      ])
      ..limit(limit);

    final debtPaymentRows = await debtPaymentsQuery.get();
    final debtPaymentList = debtPaymentRows.map((row) {
      final payment = row.readTable(_db.debtPayments);
      final debt = row.readTable(_db.debts);
      final isOwe = debt.direction == 'owe';
      return TransactionItem(
        id: -2000000 - payment.id,
        amount: payment.amount,
        description: debt.personName,
        categoryId: -2,
        kind: isOwe ? 'debt_repaid' : 'debt_received',
        source: 'debt',
        createdAt: payment.paidAt.toUtc(),
      );
    }).toList();

    // 5. Merge and sort strictly newest first across all sources (expenses, income, goal savings/withdrawals, debts)
    final combined = [
      ...txList,
      ...savingsList,
      ...debtCreationList,
      ...debtPaymentList,
    ]..sort((a, b) {
        final cmp = b.createdAt.compareTo(a.createdAt);
        if (cmp != 0) return cmp;
        return _compareSameTimestampIdsDesc(a.id, b.id);
      });

    if (combined.length > limit) {
      return combined.sublist(0, limit);
    }
    return combined;
  }

  static int _compareSameTimestampIdsDesc(int aId, int bId) {
    if (aId > 0 && bId > 0) return bId.compareTo(aId);
    if (aId < 0 && aId > -1000000 && bId < 0 && bId > -1000000) {
      return bId.abs().compareTo(aId.abs());
    }
    if (aId <= -1000000 &&
        aId > -2000000 &&
        bId <= -1000000 &&
        bId > -2000000) {
      return bId.abs().compareTo(aId.abs());
    }
    if (aId <= -2000000 && bId <= -2000000) {
      return bId.abs().compareTo(aId.abs());
    }
    return bId.compareTo(aId);
  }

  @override
  Stream<List<TransactionItem>> watchLastTransactionsForMonth(
    String yearMonth, {
    int limit = 3,
  }) {
    return _db
        .customSelect(
          'SELECT 1',
          readsFrom: {
            _db.transactions,
            _db.categories,
            _db.goalSavings,
            _db.goals,
            _db.debts,
            _db.debtPayments,
            _db.gamaeyaPayments,
            _db.gamaeyas,
            _db.gamaeyaRefunds,
          },
        )
        .watch()
        .asyncMap((_) => getLastTransactionsForMonth(yearMonth, limit: limit));
  }

  @override
  Future<List<int>> getYearsWithData({int? currentYear}) async {
    final nowYear = currentYear ?? CairoTimeHelper.nowInCairo().year;
    final Set<int> years = {nowYear};

    // 1. Years from transactions
    final txDates = await (_db.selectOnly(_db.transactions, distinct: true)
          ..addColumns([_db.transactions.createdAt]))
        .get();
    for (final row in txDates) {
      final date = row.read(_db.transactions.createdAt);
      if (date != null) {
        final y = CairoTimeHelper.toCairo(date).year;
        if (y <= nowYear) {
          years.add(y);
        }
      }
    }

    // 2. Years from month budgets
    final budgetRows = await (_db.selectOnly(_db.monthBudgets, distinct: true)
          ..addColumns([_db.monthBudgets.yearMonth]))
        .get();
    for (final row in budgetRows) {
      final ym = row.read(_db.monthBudgets.yearMonth);
      if (ym != null && _yearMonthRegex.hasMatch(ym)) {
        final y = int.tryParse(ym.split('-')[0]);
        if (y != null && y <= nowYear) {
          years.add(y);
        }
      }
    }

    final list = years.toList()..sort();
    return list;
  }

  @override
  Stream<List<int>> watchYearsWithData({int? currentYear}) {
    return _db
        .customSelect(
          'SELECT 1',
          readsFrom: {_db.transactions, _db.monthBudgets},
        )
        .watch()
        .asyncMap((_) => getYearsWithData(currentYear: currentYear));
  }

  @override
  Future<Set<int>> getMonthsWithData(int year) async {
    final Set<int> months = {};

    final (start, end) = CairoTimeHelper.yearRangeUtc(year);

    // 1. Months from transactions
    final txRows = await (_db.selectOnly(_db.transactions, distinct: true)
          ..addColumns([_db.transactions.createdAt])
          ..where(
            _db.transactions.createdAt.isBiggerOrEqualValue(start) &
                _db.transactions.createdAt.isSmallerThanValue(end),
          ))
        .get();
    for (final row in txRows) {
      final date = row.read(_db.transactions.createdAt);
      if (date != null) {
        months.add(CairoTimeHelper.toCairo(date).month);
      }
    }

    // 2. Months from budgets
    final yearPrefix = '$year-';
    final budgetRows = await (_db.selectOnly(_db.monthBudgets)
          ..addColumns([_db.monthBudgets.yearMonth])
          ..where(_db.monthBudgets.yearMonth.like('$yearPrefix%')))
        .get();
    for (final row in budgetRows) {
      final ym = row.read(_db.monthBudgets.yearMonth);
      if (ym != null && ym.length >= 7) {
        final m = int.tryParse(ym.substring(5, 7));
        if (m != null && m >= 1 && m <= 12) {
          months.add(m);
        }
      }
    }

    return months;
  }

  @override
  Stream<Set<int>> watchMonthsWithData(int year) {
    return _db
        .customSelect(
          'SELECT 1',
          readsFrom: {_db.transactions, _db.monthBudgets},
        )
        .watch()
        .asyncMap((_) => getMonthsWithData(year));
  }

  @override
  Future<List<TransactionItem>> getTransactionsForDay(DateTime day) async {
    final (start, end) = _getDayRange(day);

    final query = _db.select(_db.transactions).join([
      leftOuterJoin(
        _db.categories,
        _db.categories.id.equalsExp(_db.transactions.categoryId),
      ),
      leftOuterJoin(
        _db.gamaeyaPayments,
        _db.gamaeyaPayments.transactionId.equalsExp(_db.transactions.id),
      ),
      leftOuterJoin(
        _db.gamaeyas,
        _db.gamaeyas.payoutTransactionId.equalsExp(_db.transactions.id),
      ),
      leftOuterJoin(
        _db.gamaeyaRefunds,
        _db.gamaeyaRefunds.transactionId.equalsExp(_db.transactions.id),
      ),
    ])
      ..where(_db.transactions.source.equals('debt').not())
      ..where(
        _db.transactions.createdAt.isBiggerOrEqualValue(start) &
            _db.transactions.createdAt.isSmallerThanValue(end),
      )
      ..orderBy([OrderingTerm.desc(_db.transactions.createdAt)]);

    final rows = await query.get();
    return rows.map(_mapTransactionRow).toList();
  }

  List<DayTransactions> _groupTransactionsPerDay(List<TypedResult> rows) {
    final Map<DateTime, List<TransactionItem>> grouped = {};

    for (final row in rows) {
      final txItem = _mapTransactionRow(row);
      final cairo = CairoTimeHelper.toCairo(txItem.createdAt);
      final dateKey = DateTime.utc(cairo.year, cairo.month, cairo.day);
      grouped.putIfAbsent(dateKey, () => []).add(txItem);
    }

    final List<DayTransactions> result = [];
    final sortedKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    for (final date in sortedKeys) {
      final items = grouped[date]!;
      var expenses = 0;
      var income = 0;

      for (final item in items) {
        if (item.kind == 'expense') {
          expenses += item.amount;
        } else if (item.kind == 'income') {
          income += item.amount;
        }
      }

      result.add(
        DayTransactions(
          date: date,
          transactions: items,
          totalExpenses: expenses,
          totalIncome: income,
        ),
      );
    }

    return result;
  }

  JoinedSelectStatement _transactionsPerDayQuery(
    String yearMonth,
  ) {
    final (start, end) = _getMonthRange(yearMonth);
    return _db.select(_db.transactions).join([
      leftOuterJoin(
        _db.categories,
        _db.categories.id.equalsExp(_db.transactions.categoryId),
      ),
      leftOuterJoin(
        _db.gamaeyaPayments,
        _db.gamaeyaPayments.transactionId.equalsExp(_db.transactions.id),
      ),
      leftOuterJoin(
        _db.gamaeyas,
        _db.gamaeyas.payoutTransactionId.equalsExp(_db.transactions.id),
      ),
      leftOuterJoin(
        _db.gamaeyaRefunds,
        _db.gamaeyaRefunds.transactionId.equalsExp(_db.transactions.id),
      ),
    ])
      ..where(_db.transactions.source.equals('debt').not())
      ..where(
        _db.transactions.createdAt.isBiggerOrEqualValue(start) &
            _db.transactions.createdAt.isSmallerThanValue(end),
      )
      ..orderBy([OrderingTerm.desc(_db.transactions.createdAt)]);
  }

  @override
  Future<List<DayTransactions>> getTransactionsPerDay(String yearMonth) async {
    final query = _transactionsPerDayQuery(yearMonth);
    final rows = await query.get();
    return _groupTransactionsPerDay(rows);
  }

  @override
  Stream<List<DayTransactions>> watchTransactionsPerDay(String yearMonth) {
    final query = _transactionsPerDayQuery(yearMonth);
    return query.watch().map(_groupTransactionsPerDay);
  }

  Selectable<QueryRow> _remainingQuery(String yearMonth) {
    final (start, end) = _getMonthRange(yearMonth);
    return _db.customSelect(
      'SELECT '
      '(SELECT amount FROM month_budgets WHERE year_month = ?1) AS budget, '
      '(SELECT SUM(amount) FROM transactions WHERE kind = ?2 AND source != ?6 AND created_at >= ?3 AND created_at < ?4) AS income, '
      '(SELECT SUM(amount) FROM transactions WHERE kind = ?5 AND source != ?6 AND created_at >= ?3 AND created_at < ?4) AS expenses, '
      '(SELECT SUM(amount) FROM goal_savings WHERE saved_at >= ?3 AND saved_at < ?4) AS goal_savings, '
      '(SELECT SUM(total_amount) FROM debts WHERE direction = ?7 AND created_at >= ?3 AND created_at < ?4) AS borrowed, '
      '(SELECT SUM(total_amount) FROM debts WHERE direction = ?8 AND created_at >= ?3 AND created_at < ?4) AS lent, '
      '(SELECT SUM(p.amount) FROM debt_payments p INNER JOIN debts d ON d.id = p.debt_id WHERE d.direction = ?7 AND p.paid_at >= ?3 AND p.paid_at < ?4) AS repaid_by_me, '
      '(SELECT SUM(p.amount) FROM debt_payments p INNER JOIN debts d ON d.id = p.debt_id WHERE d.direction = ?8 AND p.paid_at >= ?3 AND p.paid_at < ?4) AS received_back, '
      '(SELECT COUNT(*) FROM debts WHERE created_at >= ?3 AND created_at < ?4) AS debt_creations_count, '
      '(SELECT COUNT(*) FROM debt_payments WHERE paid_at >= ?3 AND paid_at < ?4) AS debt_payments_count, '
      '(SELECT COALESCE(SUM(t.amount), 0) FROM transactions t INNER JOIN categories c ON c.id = t.category_id WHERE t.kind = ?5 AND t.source != ?6 AND c.name = ?9 AND t.created_at >= ?3 AND t.created_at < ?4) AS gamaeya_installments, '
      '(SELECT COALESCE(SUM(t.amount), 0) FROM transactions t INNER JOIN gamaeya_refunds r ON r.transaction_id = t.id WHERE t.kind = ?2 AND t.source != ?6 AND t.created_at >= ?3 AND t.created_at < ?4) AS gamaeya_refunds',
      variables: [
        Variable<String>(yearMonth),
        Variable<String>('income'),
        Variable<DateTime>(start),
        Variable<DateTime>(end),
        Variable<String>('expense'),
        Variable<String>('debt'),
        Variable<String>('owe'),
        Variable<String>('owed'),
        Variable<String>('جمعيات'),
      ],
      readsFrom: {
        _db.transactions,
        _db.categories,
        _db.monthBudgets,
        _db.goalSavings,
        _db.debts,
        _db.debtPayments,
        _db.gamaeyaRefunds,
      },
    );
  }

  MonthRemaining _mapRemainingRow(String yearMonth, QueryRow row) {
    final int budget = row.read<int?>('budget') ?? 0;
    final int rawIncome = row.read<int?>('income') ?? 0;
    final int rawExpenses = row.read<int?>('expenses') ?? 0;
    final int gamaeyaInstallments = row.read<int?>('gamaeya_installments') ?? 0;
    final int gamaeyaRefunds = row.read<int?>('gamaeya_refunds') ?? 0;
    final netted = GamaeyaMonthNettingHelper.applyMonthlyNetting(
      spentPiastres: rawExpenses,
      incomePiastres: rawIncome,
      gamaeyaInstallmentsPiastres: gamaeyaInstallments,
      gamaeyaRefundsPiastres: gamaeyaRefunds,
    );
    final int income = netted.netIncome;
    final int expenses = netted.netSpent;
    final int goalSavings = row.read<int?>('goal_savings') ?? 0;
    final int borrowed = row.read<int?>('borrowed') ?? 0;
    final int lent = row.read<int?>('lent') ?? 0;
    final int repaidByMe = row.read<int?>('repaid_by_me') ?? 0;
    final int receivedBack = row.read<int?>('received_back') ?? 0;
    final int debtCreationsCount = row.read<int?>('debt_creations_count') ?? 0;
    final int debtPaymentsCount = row.read<int?>('debt_payments_count') ?? 0;
    final int monthMoney = budget + income;
    final int remaining =
        monthMoney - expenses - goalSavings + borrowed - repaidByMe - lent + receivedBack;

    return MonthRemaining(
      yearMonth: yearMonth,
      budget: budget,
      income: income,
      monthMoney: monthMoney,
      expenses: expenses,
      remaining: remaining,
      goalSavings: goalSavings,
      debtLent: lent,
      debtBorrowed: borrowed,
      debtRepaidByMe: repaidByMe,
      debtReceivedBack: receivedBack,
      debtMovementCount: debtCreationsCount + debtPaymentsCount,
    );
  }

  @override
  Future<MonthRemaining> getRemainingOfMonth(String yearMonth) async {
    final row = await _remainingQuery(yearMonth).getSingle();
    return _mapRemainingRow(yearMonth, row);
  }

  @override
  Stream<MonthRemaining> watchRemainingOfMonth(String yearMonth) {
    return _remainingQuery(yearMonth)
        .watchSingle()
        .map((row) => _mapRemainingRow(yearMonth, row));
  }

  @override
  Stream<int> watchCategoryTotalForMonth({
    required int categoryId,
    required String yearMonth,
  }) {
    return _db
        .customSelect(
          'SELECT 1',
          readsFrom: {
            _db.transactions,
            _db.categories,
            _db.goalSavings,
            _db.goals,
            _db.gamaeyaRefunds,
          },
        )
        .watch()
        .asyncMap((_) async {
          final totals = await getTotalsPerCategoryPerMonth(yearMonth);
          final match =
              totals.where((c) => c.category.id == categoryId).firstOrNull;
          return match?.totalAmount ?? 0;
        });
  }

  @override
  Stream<int> watchCategoryTotalForDay({
    required int categoryId,
    required DateTime day,
  }) {
    if (categoryId < 0 || categoryId == CategoryItem.virtualSavings.id) {
      return _db
          .customSelect(
            'SELECT 1',
            readsFrom: {_db.goalSavings, _db.goals},
          )
          .watch()
          .asyncMap((_) async {
            final totals = await getCategoryTotalsForDay(day);
            final match = totals.where((c) => c.category.id == categoryId).firstOrNull;
            return match?.totalAmount ?? 0;
          });
    }
    final (start, end) = _getDayRange(day);
    return _db
        .customSelect(
          'SELECT COALESCE(SUM(amount), 0) AS total FROM transactions WHERE kind = ?1 AND source != ?5 AND category_id = ?2 AND created_at >= ?3 AND created_at < ?4',
          variables: [
            Variable<String>('expense'),
            Variable<int>(categoryId),
            Variable<DateTime>(start),
            Variable<DateTime>(end),
            Variable<String>('debt'),
          ],
          readsFrom: {_db.transactions},
        )
        .watchSingle()
        .map((row) => row.read<int>('total'));
  }

  @override
  Future<int> addTransaction({
    required int amount,
    required String description,
    required int categoryId,
    required String kind,
    required String source,
    required DateTime createdAt,
    String? note,
    double? foreignAmount,
    String? foreignCurrency,
    int? gamaeyaId,
  }) async {
    // Validate input
    if (amount <= 0) {
      throw ArgumentError('Transaction amount must be positive integer piastres.');
    }
    if (amount > 10000000000) {
      throw ArgumentError('Transaction amount exceeds maximum limit of 100,000,000 EGP.');
    }
    if (kind != 'expense' && kind != 'income') {
      throw ArgumentError('Transaction kind must be "expense" or "income".');
    }
    if (source != 'voice' &&
        source != 'text' &&
        source != 'debt' &&
        source != 'expected_income') {
      throw ArgumentError(
        'Transaction source must be "voice", "text", "debt", or "expected_income".',
      );
    }
    if (description.trim().isEmpty) {
      throw ArgumentError('Transaction description cannot be empty.');
    }

    if (kind == 'expense') {
      final cat = await (_db.select(_db.categories)
            ..where((c) => c.id.equals(categoryId)))
          .getSingleOrNull();
      if (cat != null && cat.name.trim() == 'جمعيات') {
        final result = await _gamaeyaRepo.recordInstallmentExpense(
          gamaeyaId: gamaeyaId,
          amountInPiastres: amount,
          paidAt: createdAt,
          source: source,
          note: note,
          foreignAmount: foreignAmount,
          foreignCurrency: foreignCurrency,
        );
        return result.transactionId;
      }
    }

    String? sanitizedNote;
    if (note != null) {
      final stripped = note.replaceAll(RegExp(r'[\x00-\x1F\x7F-\x9F]'), '').trim();
      if (stripped.isNotEmpty) {
        sanitizedNote = stripped.length > 40 ? stripped.substring(0, 40) : stripped;
      }
    }

    return await _db.into(_db.transactions).insert(
          TransactionsCompanion.insert(
            amount: amount,
            description: description.trim(),
            categoryId: categoryId,
            kind: kind,
            source: source,
            note: Value(sanitizedNote),
            foreignAmount: Value(foreignAmount),
            foreignCurrency: Value(foreignCurrency),
            createdAt: createdAt.toUtc(),
          ),
        );
  }

  @override
  Future<void> updateTransaction({
    required int id,
    required int amount,
    required String description,
    required int categoryId,
    String? note,
    double? foreignAmount,
    String? foreignCurrency,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Transaction amount must be strictly positive.');
    }
    if (amount > 10000000000) {
      throw ArgumentError('Transaction amount exceeds maximum limit of 100,000,000 EGP.');
    }
    final sanitizedDesc = description.trim();
    if (sanitizedDesc.isEmpty) {
      throw ArgumentError('Transaction description cannot be empty.');
    }

    String? sanitizedNote;
    if (note != null) {
      final stripped = note.replaceAll(RegExp(r'[\x00-\x1F\x7F-\x9F]'), '').trim();
      if (stripped.isNotEmpty) {
        sanitizedNote = stripped.length > 40 ? stripped.substring(0, 40) : stripped;
      }
    }

    final linkedPayment = await (_db.select(_db.gamaeyaPayments)
          ..where((p) => p.transactionId.equals(id))
          ..limit(1))
        .getSingleOrNull();
    if (linkedPayment != null) {
      throw GamaeyaLockedExpenseException();
    }

    final linkedPayout = await (_db.select(_db.gamaeyas)
          ..where((g) => g.payoutTransactionId.equals(id))
          ..limit(1))
        .getSingleOrNull();
    if (linkedPayout != null) {
      throw GamaeyaLockedExpenseException();
    }

    final linkedRefund = await (_db.select(_db.gamaeyaRefunds)
          ..where((r) => r.transactionId.equals(id))
          ..limit(1))
        .getSingleOrNull();
    if (linkedRefund != null) {
      throw GamaeyaLockedExpenseException();
    }

    final existingTx = await (_db.select(_db.transactions)..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
    if (existingTx != null &&
        existingTx.kind == 'income' &&
        (existingTx.description.startsWith('قبض جمعية ') ||
            existingTx.description.startsWith('استرجاع جمعية '))) {
      throw GamaeyaLockedExpenseException();
    }
    if (existingTx != null &&
        (existingTx.source == 'debt' ||
            existingTx.source == 'goal' ||
            existingTx.source == 'expected_income')) {
      throw UnsupportedError('لا يمكن تعديل معاملات الديون أو الأهداف أو الدخل المتوقع من قسم المصاريف. يرجى إدارتها من شاشتها الخاصة.');
    }

    final targetCat = await (_db.select(_db.categories)
          ..where((c) => c.id.equals(categoryId)))
        .getSingleOrNull();
    if (targetCat != null &&
        targetCat.name.trim() == 'جمعيات' &&
        existingTx != null &&
        existingTx.categoryId != categoryId) {
      throw ArgumentError('مينفعش تغيّر تصنيف مصروف قديم إلى جمعيات');
    }

    await (_db.update(_db.transactions)..where((tbl) => tbl.id.equals(id))).write(
      TransactionsCompanion(
        amount: Value(amount),
        description: Value(sanitizedDesc),
        categoryId: Value(categoryId),
        note: Value(sanitizedNote),
        foreignAmount: Value(foreignAmount),
        foreignCurrency: Value(foreignCurrency),
      ),
    );
  }

  @override
  Future<void> deleteTransaction(int id) async {
    if (id < 0) {
      // Negative ID corresponds to a goal saving transaction: -saving.id
      final savingId = -id;
      await (_db.delete(_db.goalSavings)..where((s) => s.id.equals(savingId))).go();
      return;
    }
    final linkedPayment = await (_db.select(_db.gamaeyaPayments)
          ..where((p) => p.transactionId.equals(id))
          ..limit(1))
        .getSingleOrNull();
    if (linkedPayment != null) {
      throw GamaeyaLockedExpenseException();
    }
    final linkedPayout = await (_db.select(_db.gamaeyas)
          ..where((g) => g.payoutTransactionId.equals(id))
          ..limit(1))
        .getSingleOrNull();
    if (linkedPayout != null) {
      throw GamaeyaLockedExpenseException();
    }
    final linkedRefund = await (_db.select(_db.gamaeyaRefunds)
          ..where((r) => r.transactionId.equals(id))
          ..limit(1))
        .getSingleOrNull();
    if (linkedRefund != null) {
      throw GamaeyaLockedExpenseException();
    }
    final existingTx = await (_db.select(_db.transactions)..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
    if (existingTx != null &&
        existingTx.kind == 'income' &&
        (existingTx.description.startsWith('قبض جمعية ') ||
            existingTx.description.startsWith('استرجاع جمعية '))) {
      throw GamaeyaLockedExpenseException();
    }
    if (existingTx != null &&
        (existingTx.source == 'debt' ||
            existingTx.source == 'expected_income')) {
      throw UnsupportedError('لا يمكن حذف معاملات الديون أو الدخل المتوقع من قسم المصاريف. يرجى إدارتها من شاشتها الخاصة.');
    }
    await (_db.delete(_db.transactions)..where((tbl) => tbl.id.equals(id))).go();
  }

  @override
  Future<void> restoreTransaction(TransactionItem transaction) async {
    if (transaction.id < 0 || transaction.source == 'goal') {
      final savingId = -transaction.id;
      final decodedGoalId = virtualCategoryIdToGoalId(transaction.categoryId);
      int? targetGoalId = decodedGoalId;
      if (targetGoalId == null) {
        final goal = await (_db.select(_db.goals)
              ..where((g) => g.name.equals(transaction.description)))
            .getSingleOrNull();
        targetGoalId = goal?.id;
      }
      if (targetGoalId != null) {
        await _db.into(_db.goalSavings).insert(
          GoalSavingsCompanion.insert(
            id: Value(savingId),
            goalId: targetGoalId,
            amount: transaction.amount,
            savedAt: transaction.createdAt.toUtc(),
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
      return;
    }
    await _db.into(_db.transactions).insert(
      TransactionsCompanion.insert(
        id: Value(transaction.id),
        amount: transaction.amount,
        description: transaction.description,
        categoryId: transaction.categoryId,
        kind: transaction.kind,
        source: transaction.source,
        createdAt: transaction.createdAt.toUtc(),
        note: Value(transaction.note),
        foreignAmount: Value(transaction.foreignAmount),
        foreignCurrency: Value(transaction.foreignCurrency),
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  @override
  Future<void> setMonthBudget({
    required String yearMonth,
    required int amount,
  }) async {
    if (!_yearMonthRegex.hasMatch(yearMonth)) {
      throw ArgumentError('Invalid yearMonth format. Expected YYYY-MM (e.g. 2026-11).');
    }
    if (amount < 0) {
      throw ArgumentError('Budget amount cannot be negative.');
    }

    await _db.into(_db.monthBudgets).insertOnConflictUpdate(
          MonthBudgetsCompanion.insert(
            yearMonth: yearMonth,
            amount: amount,
          ),
        );
  }

  @override
  Future<int?> getMonthBudget(String yearMonth) async {
    if (!_yearMonthRegex.hasMatch(yearMonth)) {
      throw ArgumentError('Invalid yearMonth format. Expected YYYY-MM.');
    }
    final row = await (_db.select(_db.monthBudgets)
          ..where((tbl) => tbl.yearMonth.equals(yearMonth)))
        .getSingleOrNull();
    return row?.amount;
  }

  @override
  Future<List<CategoryItem>> getCategories({bool includeArchived = false}) async {
    final query = _db.select(_db.categories);
    if (!includeArchived) {
      query.where((c) => c.isArchived.equals(false));
    }
    query.orderBy([
      (c) => OrderingTerm.asc(c.sortOrder),
      (c) => OrderingTerm.asc(c.id),
    ]);
    final rows = await query.get();
    return rows.map(_mapCategoryRow).toList();
  }

  @override
  Stream<List<CategoryItem>> watchCategories({bool includeArchived = false}) {
    final query = _db.select(_db.categories);
    if (!includeArchived) {
      query.where((c) => c.isArchived.equals(false));
    }
    query.orderBy([
      (c) => OrderingTerm.asc(c.sortOrder),
      (c) => OrderingTerm.asc(c.id),
    ]);
    return query.watch().map((rows) => rows.map(_mapCategoryRow).toList());
  }

  @override
  Future<CategoryItem?> getCategoryById(int id) async {
    final query = _db.select(_db.categories)..where((c) => c.id.equals(id));
    final row = await query.getSingleOrNull();
    return row == null ? null : _mapCategoryRow(row);
  }

  @override
  Future<CategoryItem?> getCategoryByName(String name) async {
    final clean = name.trim().toLowerCase();
    final query = _db.select(_db.categories);
    final rows = await query.get();
    for (final row in rows) {
      if (row.name.trim().toLowerCase() == clean) {
        return _mapCategoryRow(row);
      }
    }
    return null;
  }

  @override
  Future<int> addCategory({
    required String name,
    required String icon,
    required String color,
    bool isDefault = false,
    bool createdByAi = false,
    int sortOrder = 0,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Category name cannot be empty.');
    }
    if (trimmedName.length > 30) {
      throw ArgumentError('Category name cannot exceed 30 characters.');
    }

    final existing = await (_db.select(_db.categories)
          ..where((tbl) => tbl.name.lower().equals(trimmedName.toLowerCase())))
        .get();
    if (existing.isNotEmpty) {
      throw ArgumentError('Category name already exists.');
    }

    return await _db.into(_db.categories).insert(
          CategoriesCompanion.insert(
            name: trimmedName,
            icon: icon.trim(),
            colorHex: color.trim(),
            isDefault: Value(isDefault),
            createdByAi: Value(createdByAi),
            sortOrder: Value(sortOrder),
          ),
        );
  }

  @override
  Future<void> updateCategory({
    required int id,
    required String name,
    required String icon,
    required String color,
    bool? isArchived,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Category name cannot be empty.');
    }
    if (trimmedName.length > 30) {
      throw ArgumentError('Category name cannot exceed 30 characters.');
    }

    final category = await (_db.select(_db.categories)
          ..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
    if (category == null) {
      throw StateError('Category not found.');
    }
    if (category.isDefault) {
      throw StateError('Default categories are not editable.');
    }

    final duplicates = await (_db.select(_db.categories)
          ..where((tbl) =>
              tbl.name.lower().equals(trimmedName.toLowerCase()) &
              tbl.id.equals(id).not()))
        .get();
    if (duplicates.isNotEmpty) {
      throw ArgumentError('Category name already exists.');
    }

    await (_db.update(_db.categories)..where((tbl) => tbl.id.equals(id))).write(
      CategoriesCompanion(
        name: Value(trimmedName),
        icon: Value(icon.trim()),
        colorHex: Value(color.trim()),
        isArchived: isArchived != null ? Value(isArchived) : const Value.absent(),
      ),
    );
  }

  @override
  Future<void> archiveCategory(int id) async {
    final category = await (_db.select(_db.categories)
          ..where((c) => c.id.equals(id)))
        .getSingleOrNull();
    if (category == null) {
      throw StateError('Category not found.');
    }
    if (category.isDefault) {
      throw StateError('Default categories cannot be archived.');
    }
    await (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
      const CategoriesCompanion(
        isArchived: Value(true),
      ),
    );
  }

  @override
  Future<void> unarchiveCategory(int id) async {
    await (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
      const CategoriesCompanion(
        isArchived: Value(false),
      ),
    );
  }

  @override
  Future<int> getTransactionCountForCategory(int categoryId) async {
    final countExp = _db.transactions.id.count();
    final query = _db.selectOnly(_db.transactions)
      ..addColumns([countExp])
      ..where(_db.transactions.categoryId.equals(categoryId));
    final row = await query.getSingle();
    return row.read(countExp) ?? 0;
  }

  @override
  Future<bool> deleteCategory(int id) async {
    final category = await (_db.select(_db.categories)
          ..where((c) => c.id.equals(id)))
        .getSingleOrNull();
    if (category == null) {
      throw StateError('Category not found.');
    }
    if (category.isDefault) {
      throw StateError('Default categories cannot be deleted.');
    }
    final count = await getTransactionCountForCategory(id);
    if (count > 0) {
      await archiveCategory(id);
      return false;
    } else {
      await (_db.delete(_db.categories)..where((c) => c.id.equals(id))).go();
      return true;
    }
  }

  @override
  Future<void> saveUserRule({
    required String keyword,
    required int categoryId,
  }) async {
    final cleanKeyword = keyword.trim().toLowerCase();
    if (cleanKeyword.isEmpty) return;

    final existing = await (_db.select(_db.userRules)
          ..where((r) => r.keyword.equals(cleanKeyword)))
        .getSingleOrNull();

    if (existing != null) {
      await (_db.update(_db.userRules)..where((r) => r.id.equals(existing.id))).write(
        UserRulesCompanion(
          categoryId: Value(categoryId),
          createdAt: Value(DateTime.now().toUtc()),
        ),
      );
    } else {
      await _db.into(_db.userRules).insert(
        UserRulesCompanion.insert(
          keyword: cleanKeyword,
          categoryId: categoryId,
          createdAt: Value(DateTime.now().toUtc()),
        ),
      );
    }
  }

  @override
  Future<List<({int id, String keyword, String categoryName, int categoryId})>>
      getRecentUserRules({int limit = 50}) async {
    final query = _db.select(_db.userRules).join([
      innerJoin(
        _db.categories,
        _db.categories.id.equalsExp(_db.userRules.categoryId),
      ),
    ])
      ..orderBy([OrderingTerm.desc(_db.userRules.createdAt)])
      ..limit(limit);

    final rows = await query.get();
    return rows.map((r) {
      final rule = r.readTable(_db.userRules);
      final cat = r.readTable(_db.categories);
      return (
        id: rule.id,
        keyword: rule.keyword,
        categoryName: cat.name,
        categoryId: cat.id,
      );
    }).toList();
  }

  @override
  Future<bool> isMonthRolloverHandled({
    required String previousYearMonth,
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final userPrefix = (userId != null && userId.isNotEmpty) ? '${userId}_' : '';
    return prefs.getBool('month_rollover_handled_$userPrefix$previousYearMonth') ?? false;
  }

  @override
  Future<void> markMonthRolloverHandled({
    required String previousYearMonth,
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final userPrefix = (userId != null && userId.isNotEmpty) ? '${userId}_' : '';
    await prefs.setBool('month_rollover_handled_$userPrefix$previousYearMonth', true);
  }
}

