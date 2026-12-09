import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/utils/cairo_time_helper.dart';
import '../../domain/exceptions/gamaeya_exceptions.dart';
import '../../domain/models/gamaeya_item.dart';
import '../../domain/models/gamaeya_payment_item.dart';
import '../../domain/repositories/gamaeya_repository.dart';
import '../services/gamaeya_reminder_prefs.dart';

class GamaeyaRepositoryImpl implements GamaeyaRepository {
  GamaeyaRepositoryImpl(
    this._db, {
    DateTime Function()? clock,
    NotificationService? notificationService,
    GamaeyaReminderPrefs? reminderPrefs,
  })  : _clock = clock ?? DateTime.now,
        _notificationService =
            notificationService ?? NotificationService.instance,
        _reminderPrefs = reminderPrefs ?? GamaeyaReminderPrefs();

  final AppDatabase _db;
  final DateTime Function() _clock;
  final NotificationService _notificationService;
  final GamaeyaReminderPrefs _reminderPrefs;

  static ({int year, int month}) _monthYearForTurn(
    DateTime startDate,
    int monthNumber,
  ) {
    final utcStart = startDate.toUtc();
    final totalMonthIndex =
        (utcStart.year * 12 + (utcStart.month - 1)) + (monthNumber - 1);
    return (
      year: totalMonthIndex ~/ 12,
      month: (totalMonthIndex % 12) + 1,
    );
  }

  static const String _gamaeyaCategoryName = 'جمعيات';
  static const String _payoutDescriptionPrefix = 'قبض جمعية ';
  static const String _refundDescriptionPrefix = 'استرجاع جمعية ';

  void _validateNotFutureDate(DateTime dateUtc) {
    final pickedCairo = CairoTimeHelper.toCairo(dateUtc);
    final nowCairo = CairoTimeHelper.toCairo(_clock().toUtc());
    final pickedDay = DateTime.utc(pickedCairo.year, pickedCairo.month, pickedCairo.day);
    final today = DateTime.utc(nowCairo.year, nowCairo.month, nowCairo.day);
    if (pickedDay.isAfter(today)) {
      throw ArgumentError('لا يمكن اختيار تاريخ في المستقبل');
    }
  }

  String _sanitizeName(String name) {
    final stripped =
        name.replaceAll(RegExp(r'[\x00-\x1F\x7F-\x9F]'), '').trim();
    if (stripped.isEmpty) {
      throw ArgumentError('الاسم مطلوب');
    }
    return stripped.length > 50 ? stripped.substring(0, 50) : stripped;
  }

  void _validateFields({
    required double monthlyAmount,
    required int totalMonths,
    required int payoutTurn,
    required double payoutAmount,
  }) {
    if (monthlyAmount <= 0 || monthlyAmount.isNaN || monthlyAmount.isInfinite) {
      throw ArgumentError('القسط الشهري يجب أن يكون أكبر من الصفر');
    }
    if (monthlyAmount > 100000000) {
      throw ArgumentError('المبلغ يتجاوز الحد الأقصى');
    }
    if (totalMonths < 1) {
      throw ArgumentError('عدد الشهور يجب أن يكون ١ على الأقل');
    }
    if (payoutTurn < 1 || payoutTurn > totalMonths) {
      throw ArgumentError('دور القبض يجب أن يكون بين ١ و $totalMonths');
    }
    if (payoutAmount <= 0 || payoutAmount.isNaN || payoutAmount.isInfinite) {
      throw ArgumentError('مبلغ القبض يجب أن يكون أكبر من الصفر');
    }
    if (payoutAmount > 10000000000) {
      throw ArgumentError('مبلغ القبض يتجاوز الحد الأقصى');
    }
  }

  DateTime _normalizeStartDateUtc(DateTime date) {
    return DateTime.utc(date.year, date.month, date.day);
  }

  Future<int> _getOrCreateGamaeyaCategoryId() async {
    final cat = await (_db.select(_db.categories)
          ..where((c) => c.name.equals(_gamaeyaCategoryName))
          ..limit(1))
        .getSingleOrNull();
    if (cat != null) return cat.id;

    return await _db.into(_db.categories).insert(
          CategoriesCompanion.insert(
            name: _gamaeyaCategoryName,
            icon: 'gamaeya',
            colorHex: '#2A9D8F',
            isDefault: const Value(true),
            sortOrder: const Value(24),
            createdAt: Value(DateTime.now().toUtc()),
          ),
        );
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

    final anyCat =
        await (_db.select(_db.categories)..limit(1)).getSingleOrNull();
    return anyCat?.id ?? 1;
  }

  GamaeyaItem _mapRow(QueryRow row) {
    final startDateSec = row.read<int>('start_date');
    final createdAtSec = row.read<int>('created_at');
    final payoutTransactionId = row.read<int?>('payout_transaction_id');
    final cancelledAtSec = row.read<int?>('cancelled_at');
    final refundedPiastres = row.read<int?>('refunded_piastres') ?? 0;
    return GamaeyaItem(
      id: row.read<int>('id'),
      name: row.read<String>('name'),
      monthlyAmount: row.read<double>('monthly_amount'),
      totalMonths: row.read<int>('total_months'),
      payoutTurn: row.read<int>('payout_turn'),
      startDate:
          DateTime.fromMillisecondsSinceEpoch(startDateSec * 1000, isUtc: true),
      payoutAmount: row.read<double>('payout_amount'),
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(createdAtSec * 1000, isUtc: true),
      paidCount: row.read<int>('paid_count'),
      totalRefundedAmount: refundedPiastres / 100.0,
      payoutTransactionId: payoutTransactionId,
      hasReceivedPayout: payoutTransactionId != null,
      cancelledAt: cancelledAtSec == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              cancelledAtSec * 1000,
              isUtc: true,
            ),
    );
  }

  static const String _selectAllQuery = '''
    SELECT
      g.id,
      g.name,
      g.monthly_amount,
      g.total_months,
      g.payout_turn,
      g.start_date,
      g.payout_amount,
      g.payout_transaction_id,
      g.cancelled_at,
      g.created_at,
      COUNT(p.id) AS paid_count,
      COALESCE((SELECT SUM(r.amount) FROM gamaeya_refunds r WHERE r.gamaeya_id = g.id), 0) AS refunded_piastres
    FROM gamaeyas g
    LEFT JOIN gamaeya_payments p ON p.gamaeya_id = g.id
    GROUP BY g.id
    ORDER BY g.created_at DESC, g.id DESC;
  ''';

  static const String _selectByIdQuery = '''
    SELECT
      g.id,
      g.name,
      g.monthly_amount,
      g.total_months,
      g.payout_turn,
      g.start_date,
      g.payout_amount,
      g.payout_transaction_id,
      g.cancelled_at,
      g.created_at,
      COUNT(p.id) AS paid_count,
      COALESCE((SELECT SUM(r.amount) FROM gamaeya_refunds r WHERE r.gamaeya_id = g.id), 0) AS refunded_piastres
    FROM gamaeyas g
    LEFT JOIN gamaeya_payments p ON p.gamaeya_id = g.id
    WHERE g.id = ?1
    GROUP BY g.id
    LIMIT 1;
  ''';

  Future<GamaeyaItem> _hydrateRow(QueryRow row) async {
    final base = _mapRow(row);
    final reminder = await _reminderPrefs.getSettings(base.id);
    return base.copyWith(
      reminderEnabled: reminder.enabled,
      reminderOffsetDays: reminder.offsetDays,
    );
  }

  Future<void> _rescheduleNotificationsSafe() async {
    try {
      final all = await getGamaeyas();
      await _notificationService.rescheduleGamaeyas(all);
    } catch (_) {}
  }

  @override
  Stream<List<GamaeyaItem>> watchGamaeyas() {
    return _db
        .customSelect(
          _selectAllQuery,
          readsFrom: {_db.gamaeyas, _db.gamaeyaPayments, _db.gamaeyaRefunds},
        )
        .watch()
        .asyncMap((rows) => Future.wait(rows.map(_hydrateRow)));
  }

  @override
  Stream<GamaeyaItem?> watchGamaeyaById(int id) {
    return _db
        .customSelect(
          _selectByIdQuery,
          variables: [Variable<int>(id)],
          readsFrom: {_db.gamaeyas, _db.gamaeyaPayments, _db.gamaeyaRefunds},
        )
        .watchSingleOrNull()
        .asyncMap((row) async => row == null ? null : await _hydrateRow(row));
  }

  @override
  Stream<List<GamaeyaPaymentItem>> watchPaymentsForGamaeya(int gamaeyaId) {
    return (_db.select(_db.gamaeyaPayments)
          ..where((p) => p.gamaeyaId.equals(gamaeyaId))
          ..orderBy([
            (p) => OrderingTerm(expression: p.monthNumber, mode: OrderingMode.asc),
          ]))
        .watch()
        .map((rows) => rows
            .map((r) => GamaeyaPaymentItem(
                  id: r.id,
                  gamaeyaId: r.gamaeyaId,
                  monthNumber: r.monthNumber,
                  paidAt: r.paidAt.toUtc(),
                  transactionId: r.transactionId,
                ))
            .toList());
  }

  @override
  Future<List<GamaeyaItem>> getGamaeyas() async {
    final rows = await _db.customSelect(_selectAllQuery).get();
    return Future.wait(rows.map(_hydrateRow));
  }

  @override
  Future<GamaeyaItem?> getGamaeyaById(int id) async {
    final row = await _db
        .customSelect(_selectByIdQuery, variables: [Variable<int>(id)])
        .getSingleOrNull();
    return row == null ? null : await _hydrateRow(row);
  }

  @override
  Future<List<GamaeyaPaymentItem>> getPaymentsForGamaeya(int gamaeyaId) async {
    final rows = await (_db.select(_db.gamaeyaPayments)
          ..where((p) => p.gamaeyaId.equals(gamaeyaId))
          ..orderBy([
            (p) => OrderingTerm(expression: p.monthNumber, mode: OrderingMode.asc),
          ]))
        .get();
    return rows
        .map((r) => GamaeyaPaymentItem(
              id: r.id,
              gamaeyaId: r.gamaeyaId,
              monthNumber: r.monthNumber,
              paidAt: r.paidAt.toUtc(),
              transactionId: r.transactionId,
            ))
        .toList();
  }

  @override
  Future<int> addGamaeya({
    required String name,
    required double monthlyAmount,
    required int totalMonths,
    required int payoutTurn,
    required DateTime startDate,
    required double payoutAmount,
    bool reminderEnabled = true,
    int reminderOffsetDays = 1,
  }) async {
    final sanitizedName = _sanitizeName(name);
    _validateFields(
      monthlyAmount: monthlyAmount,
      totalMonths: totalMonths,
      payoutTurn: payoutTurn,
      payoutAmount: payoutAmount,
    );

    final id = await _db.into(_db.gamaeyas).insert(
          GamaeyasCompanion.insert(
            name: sanitizedName,
            monthlyAmount: monthlyAmount,
            totalMonths: totalMonths,
            payoutTurn: payoutTurn,
            startDate: _normalizeStartDateUtc(startDate),
            payoutAmount: payoutAmount,
            createdAt: Value(DateTime.now().toUtc()),
          ),
        );
    await _reminderPrefs.setSettings(
      gamaeyaId: id,
      enabled: reminderEnabled,
      offsetDays: reminderOffsetDays,
    );
    await _rescheduleNotificationsSafe();
    return id;
  }

  @override
  Future<void> updateGamaeya({
    required int id,
    required String name,
    required double monthlyAmount,
    required int totalMonths,
    required int payoutTurn,
    required DateTime startDate,
    required double payoutAmount,
    bool? reminderEnabled,
    int? reminderOffsetDays,
  }) async {
    final sanitizedName = _sanitizeName(name);
    final normalizedStart = _normalizeStartDateUtc(startDate);

    final shouldUpdateReminderPrefs = await _db.transaction(() async {
      final existing = await (_db.select(_db.gamaeyas)
            ..where((g) => g.id.equals(id)))
          .getSingleOrNull();
      if (existing == null) {
        throw ArgumentError('الجمعية غير موجودة');
      }

      if (existing.cancelledAt != null) {
        throw const GamaeyaCancelledException(
          'الجمعية ملغية ولا يمكن تعديلها',
        );
      }

      final payments = await (_db.select(_db.gamaeyaPayments)
            ..where((p) => p.gamaeyaId.equals(id)))
          .get();
      final paidCount = payments.length;
      final isCompleted =
          existing.totalMonths > 0 && paidCount >= existing.totalMonths;
      if (isCompleted) {
        throw const GamaeyaEditLockedException(
          'الجمعية مكتملة ولا يمكن تعديلها',
        );
      }

      final hasReceivedPayout = existing.payoutTransactionId != null;
      final existingStart = _normalizeStartDateUtc(existing.startDate);

      final monthlyChanged =
          (monthlyAmount - existing.monthlyAmount).abs() > 0.001;
      final monthsChanged = totalMonths != existing.totalMonths;
      final startChanged = normalizedStart != existingStart;
      final payoutAmountChanged =
          (payoutAmount - existing.payoutAmount).abs() > 0.001;
      final payoutTurnChanged = payoutTurn != existing.payoutTurn;

      if (hasReceivedPayout) {
        if (monthlyChanged ||
            monthsChanged ||
            startChanged ||
            payoutAmountChanged ||
            payoutTurnChanged) {
          throw const GamaeyaEditLockedException(
            'القبض اتسجّل كدخل فعلي، فمينفعش تغيّر غير الاسم بس.',
          );
        }

        await (_db.update(_db.gamaeyas)..where((g) => g.id.equals(id))).write(
          GamaeyasCompanion(name: Value(sanitizedName)),
        );
        return false;
      }

      if (paidCount > 0) {
        if (monthlyChanged ||
            monthsChanged ||
            startChanged ||
            payoutAmountChanged) {
          throw const GamaeyaEditLockedException(
            'اتقفلوا بعد ما دفعت أول قسط علشان حساباتك ماتتلخبطش.',
          );
        }
        if (payoutTurn < 1 || payoutTurn > existing.totalMonths) {
          throw ArgumentError(
            'دور القبض يجب أن يكون بين ١ و ${existing.totalMonths}',
          );
        }

        await (_db.update(_db.gamaeyas)..where((g) => g.id.equals(id))).write(
          GamaeyasCompanion(
            name: Value(sanitizedName),
            payoutTurn: Value(payoutTurn),
          ),
        );
        return true;
      }

      // paidCount == 0 && !hasReceivedPayout: all fields are editable
      _validateFields(
        monthlyAmount: monthlyAmount,
        totalMonths: totalMonths,
        payoutTurn: payoutTurn,
        payoutAmount: payoutAmount,
      );

      await (_db.update(_db.gamaeyas)..where((g) => g.id.equals(id))).write(
        GamaeyasCompanion(
          name: Value(sanitizedName),
          monthlyAmount: Value(monthlyAmount),
          totalMonths: Value(totalMonths),
          payoutTurn: Value(payoutTurn),
          startDate: Value(normalizedStart),
          payoutAmount: Value(payoutAmount),
        ),
      );
      return true;
    });

    if (shouldUpdateReminderPrefs) {
      if (reminderEnabled != null || reminderOffsetDays != null) {
        final currentPrefs = await _reminderPrefs.getSettings(id);
        await _reminderPrefs.setSettings(
          gamaeyaId: id,
          enabled: reminderEnabled ?? currentPrefs.enabled,
          offsetDays: reminderOffsetDays ?? currentPrefs.offsetDays,
        );
      }
      await _rescheduleNotificationsSafe();
    }
  }

  @override
  Future<bool> cancelGamaeya(
    int id, {
    int? refundAmountInPiastres,
    DateTime? refundedAt,
  }) async {
    if (refundAmountInPiastres != null && refundAmountInPiastres <= 0) {
      throw ArgumentError('مبلغ الاسترجاع يجب أن يكون أكبر من الصفر');
    }
    final effectiveRefundedAt = (refundedAt ?? _clock()).toUtc();
    if (refundAmountInPiastres != null) {
      _validateNotFutureDate(effectiveRefundedAt);
    }

    final deleted = await _db.transaction(() async {
      final existing = await (_db.select(_db.gamaeyas)
            ..where((g) => g.id.equals(id)))
          .getSingleOrNull();
      if (existing == null) {
        throw ArgumentError('الجمعية غير موجودة');
      }
      if (existing.cancelledAt != null) {
        if (refundAmountInPiastres != null) {
          throw const GamaeyaCancelledException();
        }
        return false;
      }

      final payments = await (_db.select(_db.gamaeyaPayments)
            ..where((p) => p.gamaeyaId.equals(id)))
          .get();

      if (existing.payoutTransactionId != null) {
        if (payments.length < existing.totalMonths) {
          throw const GamaeyaCannotCancelAfterPayoutException();
        }
        throw const GamaeyaCannotCancelAfterPayoutException(
          'الجمعية اكتملت بالفعل',
        );
      }

      if (payments.isEmpty) {
        if (refundAmountInPiastres != null) {
          throw const GamaeyaRefundNotAllowedException();
        }
        await (_db.delete(_db.gamaeyaPayments)
              ..where((p) => p.gamaeyaId.equals(id)))
            .go();
        await (_db.delete(_db.gamaeyas)..where((g) => g.id.equals(id))).go();
        return true;
      }

      if (refundAmountInPiastres != null) {
        final totalPaidPiastres =
            payments.length * (existing.monthlyAmount * 100).round();
        if (refundAmountInPiastres > totalPaidPiastres) {
          throw const GamaeyaRefundExceedsPaidException();
        }

        final catId = await _resolveDefaultIncomeCategoryId();
        final description = '$_refundDescriptionPrefix${existing.name}';
        final txId = await _db.into(_db.transactions).insert(
              TransactionsCompanion.insert(
                amount: refundAmountInPiastres,
                description: description,
                categoryId: catId,
                kind: 'income',
                source: 'text',
                createdAt: effectiveRefundedAt,
              ),
            );
        await _db.into(_db.gamaeyaRefunds).insert(
              GamaeyaRefundsCompanion.insert(
                gamaeyaId: id,
                amount: refundAmountInPiastres,
                transactionId: Value(txId),
                refundedAt: effectiveRefundedAt,
              ),
            );
      }

      await (_db.update(_db.gamaeyas)..where((g) => g.id.equals(id))).write(
        GamaeyasCompanion(
          cancelledAt: Value(_clock().toUtc()),
        ),
      );
      return false;
    });

    await _reminderPrefs.removeSettings(id);
    await _notificationService.cancelGamaeyaNotification(id);
    return deleted;
  }

  @override
  Future<int> recordGamaeyaRefund({
    required int gamaeyaId,
    required int amountInPiastres,
    DateTime? refundedAt,
  }) async {
    if (amountInPiastres <= 0) {
      throw ArgumentError('مبلغ الاسترجاع يجب أن يكون أكبر من الصفر');
    }
    final effectiveRefundedAt = (refundedAt ?? _clock()).toUtc();
    _validateNotFutureDate(effectiveRefundedAt);

    return await _db.transaction(() async {
      final existing = await (_db.select(_db.gamaeyas)
            ..where((g) => g.id.equals(gamaeyaId)))
          .getSingleOrNull();
      if (existing == null) {
        throw ArgumentError('الجمعية غير موجودة');
      }
      if (existing.cancelledAt == null || existing.payoutTransactionId != null) {
        throw const GamaeyaRefundNotAllowedException();
      }

      final payments = await (_db.select(_db.gamaeyaPayments)
            ..where((p) => p.gamaeyaId.equals(gamaeyaId)))
          .get();
      if (payments.isEmpty) {
        throw const GamaeyaRefundNotAllowedException();
      }

      final totalPaidPiastres =
          payments.length * (existing.monthlyAmount * 100).round();
      final existingRefunds = await (_db.select(_db.gamaeyaRefunds)
            ..where((r) => r.gamaeyaId.equals(gamaeyaId)))
          .get();
      final totalRefundedPiastres =
          existingRefunds.fold<int>(0, (sum, r) => sum + r.amount);
      final remainingPiastres = totalPaidPiastres - totalRefundedPiastres;

      if (remainingPiastres <= 0 || amountInPiastres > remainingPiastres) {
        throw const GamaeyaRefundExceedsPaidException();
      }

      final catId = await _resolveDefaultIncomeCategoryId();
      final description = '$_refundDescriptionPrefix${existing.name}';
      final txId = await _db.into(_db.transactions).insert(
            TransactionsCompanion.insert(
              amount: amountInPiastres,
              description: description,
              categoryId: catId,
              kind: 'income',
              source: 'text',
              createdAt: effectiveRefundedAt,
            ),
          );

      return await _db.into(_db.gamaeyaRefunds).insert(
            GamaeyaRefundsCompanion.insert(
              gamaeyaId: gamaeyaId,
              amount: amountInPiastres,
              transactionId: Value(txId),
              refundedAt: effectiveRefundedAt,
            ),
          );
    });
  }

  @override
  Future<void> deleteGamaeya(int id) async {
    await _db.transaction(() async {
      final payments = await (_db.select(_db.gamaeyaPayments)
            ..where((p) => p.gamaeyaId.equals(id)))
          .get();
      if (payments.isNotEmpty) {
        throw const GamaeyaCannotDeleteWithPaymentsException();
      }
      await (_db.delete(_db.gamaeyaPayments)
            ..where((p) => p.gamaeyaId.equals(id)))
          .go();
      await (_db.delete(_db.gamaeyas)..where((g) => g.id.equals(id))).go();
    });
    await _reminderPrefs.removeSettings(id);
    await _notificationService.cancelGamaeyaNotification(id);
  }

  @override
  Future<int> payInstallment({
    required int gamaeyaId,
    required int monthNumber,
    DateTime? paidAt,
  }) async {
    final result = await recordInstallmentExpense(
      gamaeyaId: gamaeyaId,
      monthNumber: monthNumber,
      paidAt: paidAt,
    );
    return result.paymentId;
  }

  @override
  Future<({int paymentId, int transactionId, int gamaeyaId, int monthNumber})>
      recordInstallmentExpense({
    int? gamaeyaId,
    int? amountInPiastres,
    int? monthNumber,
    DateTime? paidAt,
    String source = 'text',
    String? note,
    double? foreignAmount,
    String? foreignCurrency,
  }) async {
    final effectivePaidAt = (paidAt ?? _clock()).toUtc();
    final paidCairo = CairoTimeHelper.toCairo(effectivePaidAt);
    final paidMonthIndex = GamaeyaItem.monthIndex(paidCairo.year, paidCairo.month);

    String? sanitizedNote;
    if (note != null) {
      final stripped =
          note.replaceAll(RegExp(r'[\x00-\x1F\x7F-\x9F]'), '').trim();
      if (stripped.isNotEmpty) {
        sanitizedNote =
            stripped.length > 40 ? stripped.substring(0, 40) : stripped;
      }
    }

    return await _db.transaction(() async {
      final allGamaeyas = await (_db.select(_db.gamaeyas)
            ..orderBy([
              (g) => OrderingTerm.desc(g.createdAt),
              (g) => OrderingTerm.desc(g.id),
            ]))
          .get();
      final allPayments = await _db.select(_db.gamaeyaPayments).get();
      final paidMonthsByGamaeya = <int, Set<int>>{};
      for (final p in allPayments) {
        paidMonthsByGamaeya
            .putIfAbsent(p.gamaeyaId, () => <int>{})
            .add(p.monthNumber);
      }

      final availableGamaeyas = allGamaeyas.where((g) {
        if (g.cancelledAt != null) return false;
        final paidSet = paidMonthsByGamaeya[g.id] ?? const <int>{};
        for (int m = 1; m <= g.totalMonths; m++) {
          if (!paidSet.contains(m)) return true;
        }
        return false;
      }).toList();

      final GamaeyaData targetGamaeya;
      if (gamaeyaId != null) {
        final existingById =
            allGamaeyas.where((g) => g.id == gamaeyaId).firstOrNull;
        if (existingById == null) {
          throw ArgumentError('الجمعية غير موجودة');
        }
        if (existingById.cancelledAt != null) {
          throw const GamaeyaCancelledException();
        }
        final paidSet = paidMonthsByGamaeya[gamaeyaId] ?? const <int>{};
        if (monthNumber != null) {
          if (monthNumber < 1 || monthNumber > existingById.totalMonths) {
            throw ArgumentError('رقم الشهر غير صحيح');
          }
          if (paidSet.contains(monthNumber)) {
            throw const DuplicateGamaeyaPaymentException();
          }
        } else if (!availableGamaeyas.any((g) => g.id == gamaeyaId)) {
          throw const NoAvailableGamaeyaException();
        }
        targetGamaeya = existingById;
      } else {
        if (availableGamaeyas.isEmpty) {
          throw const NoAvailableGamaeyaException();
        }
        if (availableGamaeyas.length > 1) {
          throw const GamaeyaSelectionRequiredException();
        }
        targetGamaeya = availableGamaeyas.first;
      }

      final paidSet = paidMonthsByGamaeya[targetGamaeya.id] ?? const <int>{};
      int? earliestUnpaid;
      for (int m = 1; m <= targetGamaeya.totalMonths; m++) {
        if (!paidSet.contains(m)) {
          earliestUnpaid = m;
          break;
        }
      }
      if (earliestUnpaid == null) {
        throw const NoAvailableGamaeyaException();
      }
      if (monthNumber != null && monthNumber != earliestUnpaid) {
        if (paidSet.contains(monthNumber)) {
          throw const DuplicateGamaeyaPaymentException();
        }
        throw ArgumentError('يجب دفع الأقساط بالترتيب بدءاً من أقدم شهر غير مدفوع');
      }
      final resolvedMonth = monthNumber ?? earliestUnpaid;

      // Prevent paying an installment before its calendar month starts
      final dueMy = _monthYearForTurn(targetGamaeya.startDate, resolvedMonth);
      final dueIndex = GamaeyaItem.monthIndex(dueMy.year, dueMy.month);
      if (paidMonthIndex < dueIndex) {
        throw GamaeyaInstallmentNotDueYetException(
          year: dueMy.year,
          month: dueMy.month,
        );
      }

      final expectedPiastres = (targetGamaeya.monthlyAmount * 100).round();
      if (expectedPiastres <= 0) {
        throw ArgumentError('المبلغ يجب أن يكون أكبر من الصفر');
      }
      if (amountInPiastres != null && amountInPiastres != expectedPiastres) {
        throw GamaeyaAmountMismatchException(
          expectedAmount: targetGamaeya.monthlyAmount,
          enteredAmount: amountInPiastres / 100.0,
        );
      }

      final catId = await _getOrCreateGamaeyaCategoryId();
      final description =
          'قسط جمعية ${targetGamaeya.name} – شهر $resolvedMonth من ${targetGamaeya.totalMonths}';

      final txId = await _db.into(_db.transactions).insert(
            TransactionsCompanion.insert(
              amount: expectedPiastres,
              description: description,
              categoryId: catId,
              kind: 'expense',
              source: source,
              note: Value(sanitizedNote),
              foreignAmount: Value(foreignAmount),
              foreignCurrency: Value(foreignCurrency),
              createdAt: effectivePaidAt,
            ),
          );

      try {
        final paymentId = await _db.into(_db.gamaeyaPayments).insert(
              GamaeyaPaymentsCompanion.insert(
                gamaeyaId: targetGamaeya.id,
                monthNumber: resolvedMonth,
                transactionId: Value(txId),
                paidAt: effectivePaidAt,
              ),
            );
        return (
          paymentId: paymentId,
          transactionId: txId,
          gamaeyaId: targetGamaeya.id,
          monthNumber: resolvedMonth,
        );
      } catch (e) {
        final msg = e.toString().toLowerCase();
        if (msg.contains('unique') || msg.contains('constraint')) {
          throw const DuplicateGamaeyaPaymentException();
        }
        rethrow;
      }
    });
  }

  @override
  Future<int> receivePayout({
    required int gamaeyaId,
    DateTime? receivedAt,
  }) async {
    final effectiveReceivedAt = (receivedAt ?? _clock()).toUtc();
    final receivedCairo = CairoTimeHelper.toCairo(effectiveReceivedAt);
    final currentMonthIdx =
        GamaeyaItem.monthIndex(receivedCairo.year, receivedCairo.month);

    final txId = await _db.transaction(() async {
      final gamaeya = await (_db.select(_db.gamaeyas)
            ..where((g) => g.id.equals(gamaeyaId)))
          .getSingleOrNull();
      if (gamaeya == null) {
        throw ArgumentError('الجمعية غير موجودة');
      }
      if (gamaeya.cancelledAt != null) {
        throw const GamaeyaCancelledException();
      }
      if (gamaeya.payoutTransactionId != null) {
        throw const GamaeyaPayoutAlreadyReceivedException();
      }

      final payoutMy = _monthYearForTurn(gamaeya.startDate, gamaeya.payoutTurn);
      final payoutIdx = GamaeyaItem.monthIndex(payoutMy.year, payoutMy.month);
      if (currentMonthIdx < payoutIdx) {
        throw GamaeyaPayoutNotDueYetException(
          year: payoutMy.year,
          month: payoutMy.month,
        );
      }

      final payments = await (_db.select(_db.gamaeyaPayments)
            ..where((p) => p.gamaeyaId.equals(gamaeyaId)))
          .get();
      final paidMonths = payments.map((p) => p.monthNumber).toSet();
      int unpaidDueCount = 0;
      for (int m = 1; m <= gamaeya.totalMonths; m++) {
        if (paidMonths.contains(m)) continue;
        final dueMy = _monthYearForTurn(gamaeya.startDate, m);
        final dueIdx = GamaeyaItem.monthIndex(dueMy.year, dueMy.month);
        if (currentMonthIdx >= dueIdx) {
          unpaidDueCount++;
        }
      }
      if (unpaidDueCount > 0) {
        throw GamaeyaUnpaidInstallmentsBeforePayoutException(
          unpaidCount: unpaidDueCount,
        );
      }

      final description = '$_payoutDescriptionPrefix${gamaeya.name}';
      final catId = await _resolveDefaultIncomeCategoryId();
      final amountPiastres = (gamaeya.payoutAmount * 100).round();
      if (amountPiastres <= 0) {
        throw ArgumentError('مبلغ القبض يجب أن يكون أكبر من الصفر');
      }

      final txId = await _db.into(_db.transactions).insert(
            TransactionsCompanion.insert(
              amount: amountPiastres,
              description: description,
              categoryId: catId,
              kind: 'income',
              source: 'text',
              createdAt: effectiveReceivedAt,
            ),
          );
      final updatedCount = await (_db.update(_db.gamaeyas)
            ..where(
              (g) => g.id.equals(gamaeyaId) & g.payoutTransactionId.isNull(),
            ))
          .write(GamaeyasCompanion(payoutTransactionId: Value(txId)));
      if (updatedCount != 1) {
        throw const GamaeyaPayoutAlreadyReceivedException();
      }
      return txId;
    });
    await _notificationService.cancelGamaeyaNotification(gamaeyaId);
    return txId;
  }
}
