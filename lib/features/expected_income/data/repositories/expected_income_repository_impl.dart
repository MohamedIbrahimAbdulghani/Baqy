import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/services/notification_service.dart';
import '../../domain/models/expected_income_frequency.dart';
import '../../domain/models/expected_income_plan.dart';
import '../../domain/models/expected_income_receipt.dart';
import '../../domain/models/expected_income_received_entry.dart';
import '../../domain/repositories/expected_income_repository.dart';
import '../../domain/utils/expected_income_calculator.dart';

/// Concrete implementation of [ExpectedIncomeRepository] backed by Drift SQLite [AppDatabase].
class ExpectedIncomeRepositoryImpl implements ExpectedIncomeRepository {
  ExpectedIncomeRepositoryImpl(
    this._db, {
    NotificationService? notificationService,
    DateTime Function()? clock,
  })  : _notificationService = notificationService ?? NotificationService.instance,
        _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final NotificationService _notificationService;
  final DateTime Function() _clock;

  ExpectedIncomePlan _planToEntity(ExpectedIncomePlanData row) {
    return ExpectedIncomePlan(
      id: row.id,
      name: row.name,
      amount: row.amount,
      frequency: ExpectedIncomeFrequency.fromString(row.frequency),
      firstDueDate: row.firstDueDate.toUtc(),
      reminderEnabled: row.reminderEnabled,
      reminderOffsetDays: row.reminderOffsetDays,
      createdAt: row.createdAt.toUtc(),
      deletedAt: row.deletedAt?.toUtc(),
    );
  }

  ExpectedIncomeReceipt _receiptToEntity(ExpectedIncomeReceiptData row) {
    return ExpectedIncomeReceipt(
      id: row.id,
      planId: row.planId,
      dueDate: row.dueDate.toUtc(),
      status: row.status,
      receivedAmount: row.receivedAmount,
      receivedAt: row.receivedAt?.toUtc(),
      transactionId: row.transactionId,
    );
  }

  @override
  Stream<List<ExpectedIncomePlan>> watchAllPlans({bool includeDeleted = false}) {
    final query = _db.select(_db.expectedIncomePlans);
    if (!includeDeleted) {
      query.where((p) => p.deletedAt.isNull());
    }
    query.orderBy([(p) => OrderingTerm.asc(p.id)]);
    return query.watch().map((rows) => rows.map(_planToEntity).toList());
  }

  @override
  Stream<List<ExpectedIncomeReceipt>> watchAllReceipts() {
    final query = _db.select(_db.expectedIncomeReceipts)
      ..orderBy([
        (r) => OrderingTerm.desc(r.dueDate),
        (r) => OrderingTerm.desc(r.id),
      ]);
    return query.watch().map((rows) => rows.map(_receiptToEntity).toList());
  }

  @override
  Stream<List<ExpectedIncomeReceivedEntry>> watchReceiptEntries() {
    final query = _db.select(_db.expectedIncomeReceipts).join([
      innerJoin(
        _db.expectedIncomePlans,
        _db.expectedIncomePlans.id.equalsExp(_db.expectedIncomeReceipts.planId),
      ),
    ])
      ..orderBy([
        OrderingTerm.desc(_db.expectedIncomeReceipts.receivedAt),
        OrderingTerm.desc(_db.expectedIncomeReceipts.dueDate),
        OrderingTerm.desc(_db.expectedIncomeReceipts.id),
      ]);

    return query.watch().map((rows) {
      return rows.map((row) {
        final r = row.readTable(_db.expectedIncomeReceipts);
        final p = row.readTable(_db.expectedIncomePlans);
        return ExpectedIncomeReceivedEntry(
          receipt: _receiptToEntity(r),
          planName: p.name,
          plannedAmount: p.amount,
        );
      }).toList();
    });
  }

  @override
  Future<List<ExpectedIncomePlan>> getAllPlans({bool includeDeleted = false}) async {
    final query = _db.select(_db.expectedIncomePlans);
    if (!includeDeleted) {
      query.where((p) => p.deletedAt.isNull());
    }
    query.orderBy([(p) => OrderingTerm.asc(p.id)]);
    final rows = await query.get();
    return rows.map(_planToEntity).toList();
  }

  @override
  Future<List<ExpectedIncomeReceipt>> getAllReceipts() async {
    final rows = await _db.select(_db.expectedIncomeReceipts).get();
    return rows.map(_receiptToEntity).toList();
  }

  @override
  Future<ExpectedIncomePlan?> getPlanById(int id) async {
    final row = await (_db.select(_db.expectedIncomePlans)
          ..where((p) => p.id.equals(id)))
        .getSingleOrNull();
    return row != null ? _planToEntity(row) : null;
  }

  @override
  Future<int> addPlan({
    required String name,
    required int amount,
    required ExpectedIncomeFrequency frequency,
    required DateTime firstDueDate,
    required bool reminderEnabled,
    required int reminderOffsetDays,
  }) async {
    final sanitizedName = _validateAndSanitizeName(name);
    _validateAmount(amount);
    _validateOffsetDays(reminderOffsetDays);

    final calDate = ExpectedIncomeCalculator.toCairoCalendarDate(firstDueDate);
    final storedDue = ExpectedIncomeCalculator.cairoDateToUtc(
      calDate.year,
      calDate.month,
      calDate.day,
    );

    final id = await _db.into(_db.expectedIncomePlans).insert(
          ExpectedIncomePlansCompanion.insert(
            name: sanitizedName,
            amount: amount,
            frequency: frequency.value,
            firstDueDate: storedDue,
            reminderEnabled: Value(reminderEnabled),
            reminderOffsetDays: Value(reminderOffsetDays),
            createdAt: DateTime.now().toUtc(),
          ),
        );

    await _rescheduleAllNotifications();
    return id;
  }

  @override
  Future<void> updatePlan({
    required int id,
    required String name,
    required int amount,
    required ExpectedIncomeFrequency frequency,
    required DateTime firstDueDate,
    required bool reminderEnabled,
    required int reminderOffsetDays,
  }) async {
    final sanitizedName = _validateAndSanitizeName(name);
    _validateAmount(amount);
    _validateOffsetDays(reminderOffsetDays);

    final existing = await getPlanById(id);
    if (existing == null || existing.isDeleted) {
      throw ArgumentError('مصدر الدخل غير موجود');
    }

    final calDate = ExpectedIncomeCalculator.toCairoCalendarDate(firstDueDate);
    final storedDue = ExpectedIncomeCalculator.cairoDateToUtc(
      calDate.year,
      calDate.month,
      calDate.day,
    );

    await (_db.update(_db.expectedIncomePlans)..where((p) => p.id.equals(id)))
        .write(
      ExpectedIncomePlansCompanion(
        name: Value(sanitizedName),
        amount: Value(amount),
        frequency: Value(frequency.value),
        firstDueDate: Value(storedDue),
        reminderEnabled: Value(reminderEnabled),
        reminderOffsetDays: Value(reminderOffsetDays),
      ),
    );

    await _rescheduleAllNotifications();
  }

  @override
  Future<void> softDeletePlan(int id) async {
    await (_db.update(_db.expectedIncomePlans)..where((p) => p.id.equals(id)))
        .write(
      ExpectedIncomePlansCompanion(
        deletedAt: Value(DateTime.now().toUtc()),
      ),
    );

    await _notificationService.cancelExpectedIncomeNotification(id);
  }

  @override
  Future<int> confirmReceipt({
    required int planId,
    required DateTime dueDate,
    required int amount,
    required DateTime receivedAt,
  }) async {
    _validateAmount(amount);

    final calDue = ExpectedIncomeCalculator.toCairoCalendarDate(dueDate);
    if (!ExpectedIncomeCalculator.isDueInCurrentOrPastCairoMonth(
      calDue,
      now: _clock(),
    )) {
      throw ArgumentError('لا يمكن استلام دخل لم يحن شهر استحقاقه بعد');
    }
    final storedDue = ExpectedIncomeCalculator.cairoDateToUtc(
      calDue.year,
      calDue.month,
      calDue.day,
    );

    final receiptId = await _db.transaction(() async {
      final planRow = await (_db.select(_db.expectedIncomePlans)
            ..where((p) => p.id.equals(planId)))
          .getSingleOrNull();
      if (planRow == null || planRow.deletedAt != null) {
        throw ArgumentError('مصدر الدخل غير موجود');
      }

      // Check that no receipt already exists for the same plan and same Cairo calendar date
      final existingForPlan = await (_db.select(_db.expectedIncomeReceipts)
            ..where((r) => r.planId.equals(planId)))
          .get();
      for (final row in existingForPlan) {
        if (ExpectedIncomeCalculator.toCairoCalendarDate(row.dueDate) == calDue) {
          return row.id;
        }
      }

      final catId = await _resolveDefaultIncomeCategoryId();
      final txId = await _db.into(_db.transactions).insert(
            TransactionsCompanion.insert(
              amount: amount,
              description: planRow.name,
              categoryId: catId,
              kind: 'income',
              source: 'expected_income',
              createdAt: receivedAt.toUtc(),
            ),
          );

      return await _db.into(_db.expectedIncomeReceipts).insert(
            ExpectedIncomeReceiptsCompanion.insert(
              planId: planId,
              dueDate: storedDue,
              status: 'received',
              receivedAmount: Value(amount),
              receivedAt: Value(receivedAt.toUtc()),
              transactionId: Value(txId),
            ),
          );
    });

    await _rescheduleAllNotifications();
    return receiptId;
  }

  @override
  Future<int> skipOccurrence({
    required int planId,
    required DateTime dueDate,
  }) async {
    final calDue = ExpectedIncomeCalculator.toCairoCalendarDate(dueDate);
    final storedDue = ExpectedIncomeCalculator.cairoDateToUtc(
      calDue.year,
      calDue.month,
      calDue.day,
    );

    final receiptId = await _db.transaction(() async {
      final planRow = await (_db.select(_db.expectedIncomePlans)
            ..where((p) => p.id.equals(planId)))
          .getSingleOrNull();
      if (planRow == null || planRow.deletedAt != null) {
        throw ArgumentError('مصدر الدخل غير موجود');
      }

      final existingForPlan = await (_db.select(_db.expectedIncomeReceipts)
            ..where((r) => r.planId.equals(planId)))
          .get();
      for (final row in existingForPlan) {
        if (ExpectedIncomeCalculator.toCairoCalendarDate(row.dueDate) == calDue) {
          return row.id;
        }
      }

      return await _db.into(_db.expectedIncomeReceipts).insert(
            ExpectedIncomeReceiptsCompanion.insert(
              planId: planId,
              dueDate: storedDue,
              status: 'skipped',
            ),
          );
    });

    await _rescheduleAllNotifications();
    return receiptId;
  }

  Future<int> _resolveDefaultIncomeCategoryId() async {
    final activeCat = await (_db.select(_db.categories)
          ..where((c) => c.isArchived.equals(false))
          ..orderBy([
            (c) => OrderingTerm.asc(c.sortOrder),
            (c) => OrderingTerm.asc(c.id),
          ])
          ..limit(1))
        .getSingleOrNull();
    if (activeCat != null) return activeCat.id;

    final anyCat = await (_db.select(_db.categories)..limit(1)).getSingleOrNull();
    return anyCat?.id ?? 1;
  }

  Future<void> _rescheduleAllNotifications() async {
    final plans = await getAllPlans(includeDeleted: false);
    final receipts = await getAllReceipts();
    await _notificationService.rescheduleExpectedIncomes(plans, receipts);
  }

  String _validateAndSanitizeName(String raw) {
    final stripped = raw.replaceAll(RegExp(r'[\x00-\x1F\x7F-\x9F]'), '').trim();
    if (stripped.isEmpty) {
      throw ArgumentError('الاسم مطلوب ولا يمكن تركه فارغاً');
    }
    if (stripped.length > 40) {
      throw ArgumentError('الاسم يجب ألا يتجاوز ٤٠ حرفاً');
    }
    return stripped;
  }

  void _validateAmount(int amountPiastres) {
    if (amountPiastres <= 0) {
      throw ArgumentError('المبلغ يجب أن يكون أكبر من صفر');
    }
    const maxPiastres = 100000000 * 100;
    if (amountPiastres > maxPiastres) {
      throw ArgumentError('الحد الأقصى للمبلغ ١٠٠,٠٠٠,٠٠٠ جنيه');
    }
  }

  void _validateOffsetDays(int offsetDays) {
    if (offsetDays != 0 && offsetDays != 1 && offsetDays != 3) {
      throw ArgumentError('أيام التنبيه يجب أن تكون ٠ أو ١ أو ٣ أيام');
    }
  }
}
