import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../domain/models/expected_income_frequency.dart';
import '../../domain/models/expected_income_plan.dart';
import '../../domain/models/expected_income_receipt.dart';
import '../../domain/models/expected_income_receipt_part.dart';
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
  final Map<int, Future<void>> _inFlightByPlan = {};

  Future<T> _serializeForPlan<T>(int planId, Future<T> Function() action) {
    final prev = _inFlightByPlan[planId] ?? Future<void>.value();
    final future = prev.catchError((_) {}).then((_) => action());
    final tracker = future.then((_) {}, onError: (_) {});
    _inFlightByPlan[planId] = tracker;
    return future.whenComplete(() {
      if (identical(_inFlightByPlan[planId], tracker)) {
        _inFlightByPlan.remove(planId);
      }
    });
  }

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

  ExpectedIncomeReceiptPart _partToEntity(ExpectedIncomeReceiptPartData row) {
    return ExpectedIncomeReceiptPart(
      id: row.id,
      receiptId: row.receiptId,
      amount: row.amount,
      receivedAt: row.receivedAt.toUtc(),
      transactionId: row.transactionId,
    );
  }

  ExpectedIncomeReceipt _receiptToEntity(
    ExpectedIncomeReceiptData row, {
    List<ExpectedIncomeReceiptPart> parts = const [],
  }) {
    final sortedParts = List<ExpectedIncomeReceiptPart>.from(parts)
      ..sort((a, b) {
        final cmp = a.receivedAt.compareTo(b.receivedAt);
        return cmp != 0 ? cmp : a.id.compareTo(b.id);
      });
    return ExpectedIncomeReceipt(
      id: row.id,
      planId: row.planId,
      dueDate: row.dueDate.toUtc(),
      status: row.status,
      receivedAmount: row.receivedAmount,
      receivedAt: row.receivedAt?.toUtc(),
      transactionId: row.transactionId,
      nextDueDate: row.nextDueDate?.toUtc(),
      parts: sortedParts,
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
    final query = _db.select(_db.expectedIncomeReceipts).join([
      leftOuterJoin(
        _db.expectedIncomeReceiptParts,
        _db.expectedIncomeReceiptParts.receiptId
            .equalsExp(_db.expectedIncomeReceipts.id),
      ),
    ])
      ..orderBy([
        OrderingTerm.desc(_db.expectedIncomeReceipts.dueDate),
        OrderingTerm.desc(_db.expectedIncomeReceipts.id),
        OrderingTerm.asc(_db.expectedIncomeReceiptParts.receivedAt),
        OrderingTerm.asc(_db.expectedIncomeReceiptParts.id),
      ]);

    return query.watch().map((rows) {
      final receiptRows = <int, ExpectedIncomeReceiptData>{};
      final partsByReceipt = <int, List<ExpectedIncomeReceiptPart>>{};
      final orderedIds = <int>[];

      for (final row in rows) {
        final r = row.readTable(_db.expectedIncomeReceipts);
        if (!receiptRows.containsKey(r.id)) {
          receiptRows[r.id] = r;
          orderedIds.add(r.id);
        }
        final p = row.readTableOrNull(_db.expectedIncomeReceiptParts);
        if (p != null) {
          partsByReceipt.putIfAbsent(r.id, () => []).add(_partToEntity(p));
        }
      }

      return [
        for (final id in orderedIds)
          _receiptToEntity(
            receiptRows[id]!,
            parts: partsByReceipt[id] ?? const [],
          ),
      ];
    });
  }

  @override
  Stream<List<ExpectedIncomeReceivedEntry>> watchReceiptEntries() {
    final query = _db.select(_db.expectedIncomeReceipts).join([
      innerJoin(
        _db.expectedIncomePlans,
        _db.expectedIncomePlans.id.equalsExp(_db.expectedIncomeReceipts.planId),
      ),
      leftOuterJoin(
        _db.expectedIncomeReceiptParts,
        _db.expectedIncomeReceiptParts.receiptId
            .equalsExp(_db.expectedIncomeReceipts.id),
      ),
    ])
      ..orderBy([
        OrderingTerm.desc(_db.expectedIncomeReceipts.receivedAt),
        OrderingTerm.desc(_db.expectedIncomeReceipts.dueDate),
        OrderingTerm.desc(_db.expectedIncomeReceipts.id),
        OrderingTerm.asc(_db.expectedIncomeReceiptParts.receivedAt),
        OrderingTerm.asc(_db.expectedIncomeReceiptParts.id),
      ]);

    return query.watch().map((rows) {
      final receiptRows = <int, ExpectedIncomeReceiptData>{};
      final planRows = <int, ExpectedIncomePlanData>{};
      final partsByReceipt = <int, List<ExpectedIncomeReceiptPart>>{};
      final orderedIds = <int>[];

      for (final row in rows) {
        final r = row.readTable(_db.expectedIncomeReceipts);
        final plan = row.readTable(_db.expectedIncomePlans);
        if (!receiptRows.containsKey(r.id)) {
          receiptRows[r.id] = r;
          planRows[r.id] = plan;
          orderedIds.add(r.id);
        }
        final part = row.readTableOrNull(_db.expectedIncomeReceiptParts);
        if (part != null) {
          partsByReceipt.putIfAbsent(r.id, () => []).add(_partToEntity(part));
        }
      }

      return [
        for (final id in orderedIds)
          ExpectedIncomeReceivedEntry(
            receipt: _receiptToEntity(
              receiptRows[id]!,
              parts: partsByReceipt[id] ?? const [],
            ),
            planName: planRows[id]!.name,
            plannedAmount: planRows[id]!.amount,
          ),
      ];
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
    final receiptRows = await _db.select(_db.expectedIncomeReceipts).get();
    final partRows = await _db.select(_db.expectedIncomeReceiptParts).get();
    final partsByReceipt = <int, List<ExpectedIncomeReceiptPart>>{};
    for (final p in partRows) {
      partsByReceipt.putIfAbsent(p.receiptId, () => []).add(_partToEntity(p));
    }
    return receiptRows
        .map((r) => _receiptToEntity(r, parts: partsByReceipt[r.id] ?? const []))
        .toList();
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
    DateTime? partialNextDueDate,
    bool updatePartialNextDueDate = false,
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

    final DateTime? storedPartialNextDue;
    if (updatePartialNextDueDate && partialNextDueDate != null) {
      final calNext =
          ExpectedIncomeCalculator.toCairoCalendarDate(partialNextDueDate);
      storedPartialNextDue = ExpectedIncomeCalculator.cairoDateToUtc(
        calNext.year,
        calNext.month,
        calNext.day,
      );
    } else {
      storedPartialNextDue = null;
    }

    await _db.transaction(() async {
      final partialReceipts = await (_db.select(_db.expectedIncomeReceipts)
            ..where((r) => r.planId.equals(id) & r.status.equals('partial')))
          .get();

      if (partialReceipts.isNotEmpty && amount != existing.amount) {
        throw ArgumentError('مينفعش تعدّل المبلغ بعد ما استلمت جزء منه');
      }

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

      if (updatePartialNextDueDate && partialReceipts.isNotEmpty) {
        for (final pr in partialReceipts) {
          await (_db.update(_db.expectedIncomeReceipts)
                ..where((r) => r.id.equals(pr.id)))
              .write(
            ExpectedIncomeReceiptsCompanion(
              nextDueDate: Value(storedPartialNextDue),
            ),
          );
        }
      }
    });

    if (updatePartialNextDueDate && storedPartialNextDue != null) {
      await _clearPartialCatchupFlag(id, storedPartialNextDue);
    }

    await _rescheduleAllNotifications();
  }

  @override
  Future<void> softDeletePlan(int id) async {
    final partialReceipts = await (_db.select(_db.expectedIncomeReceipts)
          ..where((r) => r.planId.equals(id) & r.status.equals('partial')))
        .get();

    if (partialReceipts.isNotEmpty) {
      int totalReceivedPiastres = 0;
      for (final pr in partialReceipts) {
        final parts = await (_db.select(_db.expectedIncomeReceiptParts)
              ..where((p) => p.receiptId.equals(pr.id)))
            .get();
        totalReceivedPiastres += parts.isNotEmpty
            ? parts.fold<int>(0, (sum, p) => sum + p.amount)
            : (pr.receivedAmount ?? 0);
      }
      final receivedStr = NumberFormatter.formatCurrency(
        totalReceivedPiastres ~/ 100,
        isArabic: true,
      );
      throw ArgumentError('استلمت منه $receivedStr جنيه، مينفعش يتحذف');
    }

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
    DateTime? nextDueDate,
  }) {
    return _serializeForPlan(planId, () async {
      _validateAmount(amount);

      final now = _clock();
      final calDue = ExpectedIncomeCalculator.toCairoCalendarDate(dueDate);
      if (!ExpectedIncomeCalculator.isDueInCurrentOrPastCairoMonth(
        calDue,
        now: now,
      )) {
        throw ArgumentError('لا يمكن استلام دخل لم يحن شهر استحقاقه بعد');
      }

      final calReceived = ExpectedIncomeCalculator.toCairoCalendarDate(receivedAt);
      final calToday = ExpectedIncomeCalculator.toCairoCalendarDate(now);
      if (calReceived.isAfter(calToday)) {
        throw ArgumentError('لا يمكن تسجيل استلام بتاريخ في المستقبل');
      }

      final storedDue = ExpectedIncomeCalculator.cairoDateToUtc(
        calDue.year,
        calDue.month,
        calDue.day,
      );

      final DateTime? storedNextDue;
      if (nextDueDate != null) {
        final calNext = ExpectedIncomeCalculator.toCairoCalendarDate(nextDueDate);
        storedNextDue = ExpectedIncomeCalculator.cairoDateToUtc(
          calNext.year,
          calNext.month,
          calNext.day,
        );
      } else {
        storedNextDue = null;
      }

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
        ExpectedIncomeReceiptData? existingRow;
        for (final row in existingForPlan) {
          if (ExpectedIncomeCalculator.toCairoCalendarDate(row.dueDate) == calDue) {
            existingRow = row;
            break;
          }
        }

        if (existingRow != null &&
            (existingRow.status == 'skipped' || existingRow.status == 'closed')) {
          return existingRow.id;
        }

        List<ExpectedIncomeReceiptPartData> existingParts = const [];
        int receivedSoFar = 0;
        if (existingRow != null) {
          existingParts = await (_db.select(_db.expectedIncomeReceiptParts)
                ..where((p) => p.receiptId.equals(existingRow!.id))
                ..orderBy([
                  (p) => OrderingTerm.asc(p.receivedAt),
                  (p) => OrderingTerm.asc(p.id),
                ]))
              .get();
          receivedSoFar = existingParts.isNotEmpty
              ? existingParts.fold<int>(0, (sum, p) => sum + p.amount)
              : (existingRow.receivedAmount ?? 0);
        }

        final isAlreadyComplete = existingRow != null &&
            (existingRow.status == 'received' ||
                existingRow.status == 'closed' ||
                receivedSoFar >= planRow.amount);
        final remainingBefore = isAlreadyComplete
            ? 0
            : (planRow.amount - receivedSoFar).clamp(0, planRow.amount);

        if (remainingBefore == 0) {
          // Preserve idempotent double-tap behavior when the occurrence is already complete
          // with the exact same completion call, while rejecting extra over-remaining calls.
          final isSameFullTap = amount == planRow.amount;
          final isSameFinalPartTap = existingParts.isNotEmpty &&
              existingParts.last.amount == amount &&
              receivedAt
                      .toUtc()
                      .difference(existingParts.last.receivedAt.toUtc())
                      .inSeconds
                      .abs() <=
                  5;
          if (isSameFullTap || isSameFinalPartTap) {
            return existingRow!.id;
          }
          throw ArgumentError(
            'المبلغ أكبر من المتبقي (${NumberFormatter.formatCurrency(0, isArabic: true)} جنيه)',
          );
        }

        if (amount > remainingBefore) {
          final remEgp = remainingBefore ~/ 100;
          throw ArgumentError(
            'المبلغ أكبر من المتبقي (${NumberFormatter.formatCurrency(remEgp, isArabic: true)} جنيه)',
          );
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

        final newTotal = receivedSoFar + amount;
        final isNowComplete = newTotal >= planRow.amount;
        final newStatus = isNowComplete ? 'received' : 'partial';
        final effectiveNextDue = isNowComplete ? null : storedNextDue;

        final int targetReceiptId;
        if (existingRow == null) {
          targetReceiptId = await _db.into(_db.expectedIncomeReceipts).insert(
                ExpectedIncomeReceiptsCompanion.insert(
                  planId: planId,
                  dueDate: storedDue,
                  status: newStatus,
                  receivedAmount: Value(newTotal),
                  receivedAt: Value(receivedAt.toUtc()),
                  transactionId: Value(txId),
                  nextDueDate: Value(effectiveNextDue),
                ),
              );
        } else {
          targetReceiptId = existingRow.id;
          await (_db.update(_db.expectedIncomeReceipts)
                ..where((r) => r.id.equals(targetReceiptId)))
              .write(
            ExpectedIncomeReceiptsCompanion(
              status: Value(newStatus),
              receivedAmount: Value(newTotal),
              receivedAt: Value(receivedAt.toUtc()),
              nextDueDate: Value(effectiveNextDue),
            ),
          );
        }

        await _db.into(_db.expectedIncomeReceiptParts).insert(
              ExpectedIncomeReceiptPartsCompanion.insert(
                receiptId: targetReceiptId,
                amount: amount,
                receivedAt: receivedAt.toUtc(),
                transactionId: Value(txId),
              ),
            );

        return targetReceiptId;
      });

      if (storedNextDue != null) {
        await _clearPartialCatchupFlag(planId, storedNextDue);
      }
      await _rescheduleAllNotifications();
      return receiptId;
    });
  }

  @override
  Future<int> closePartialOccurrence({
    required int planId,
    required DateTime dueDate,
  }) {
    return _serializeForPlan(planId, () async {
      final calDue = ExpectedIncomeCalculator.toCairoCalendarDate(dueDate);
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
        ExpectedIncomeReceiptData? existingRow;
        for (final row in existingForPlan) {
          if (ExpectedIncomeCalculator.toCairoCalendarDate(row.dueDate) == calDue) {
            existingRow = row;
            break;
          }
        }

        if (existingRow == null || existingRow.status != 'partial') {
          throw ArgumentError('لا توجد دفعة جزئية مفتوحة لهذا الميعاد');
        }

        final parts = await (_db.select(_db.expectedIncomeReceiptParts)
              ..where((p) => p.receiptId.equals(existingRow!.id)))
            .get();
        final receivedTotal = parts.isNotEmpty
            ? parts.fold<int>(0, (sum, p) => sum + p.amount)
            : (existingRow.receivedAmount ?? 0);

        await (_db.update(_db.expectedIncomeReceipts)
              ..where((r) => r.id.equals(existingRow!.id)))
            .write(
          ExpectedIncomeReceiptsCompanion(
            status: const Value('closed'),
            receivedAmount: Value(receivedTotal),
            nextDueDate: const Value(null),
          ),
        );

        return existingRow.id;
      });

      await _rescheduleAllNotifications();
      return receiptId;
    });
  }

  Future<void> _clearPartialCatchupFlag(int planId, DateTime nextDueUtc) async {
    try {
      final cal = ExpectedIncomeCalculator.toCairoCalendarDate(nextDueUtc);
      final key =
          'expected_income_partial_catchup_${planId}_${cal.year}_${cal.month}_${cal.day}';
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } catch (_) {}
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
