import '../models/gamaeya_item.dart';
import '../models/gamaeya_payment_item.dart';

abstract class GamaeyaRepository {
  /// Watches all gamaeyas with their paid installment counts and payout status.
  Stream<List<GamaeyaItem>> watchGamaeyas();

  /// Watches a single gamaeya by ID.
  Stream<GamaeyaItem?> watchGamaeyaById(int id);

  /// Watches all paid installments for a specific gamaeya, ordered by monthNumber asc.
  Stream<List<GamaeyaPaymentItem>> watchPaymentsForGamaeya(int gamaeyaId);

  /// Gets all gamaeyas.
  Future<List<GamaeyaItem>> getGamaeyas();

  /// Gets a single gamaeya by ID.
  Future<GamaeyaItem?> getGamaeyaById(int id);

  /// Gets all payments for a specific gamaeya.
  Future<List<GamaeyaPaymentItem>> getPaymentsForGamaeya(int gamaeyaId);

  /// Adds a new gamaeya.
  Future<int> addGamaeya({
    required String name,
    required double monthlyAmount,
    required int totalMonths,
    required int payoutTurn,
    required DateTime startDate,
    required double payoutAmount,
    bool reminderEnabled = true,
    int reminderOffsetDays = 1,
  });

  /// Updates an existing gamaeya while strictly enforcing state-based field locks.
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
  });

  /// Cancels a gamaeya.
  /// If nothing was paid and nothing was received, deletes the group completely (returns true).
  /// Otherwise marks it cancelled (returns false) while preserving all transactions and cancelling reminders.
  /// If [refundAmountInPiastres] is provided (> 0 and <= total paid), records a refund income transaction
  /// and cancels the gamaeya in ONE database transaction.
  Future<bool> cancelGamaeya(
    int id, {
    int? refundAmountInPiastres,
    DateTime? refundedAt,
  });

  /// Records a refund income transaction for an already cancelled gamaeya.
  /// Validates that [amountInPiastres] > 0 and <= (totalPaid - totalRefunded).
  Future<int> recordGamaeyaRefund({
    required int gamaeyaId,
    required int amountInPiastres,
    DateTime? refundedAt,
  });

  /// Deletes a gamaeya only if it has zero paid installments.
  /// Any already recorded transactions are preserved.
  Future<void> deleteGamaeya(int id);

  /// Pays an installment for [monthNumber] in ONE database transaction:
  /// inserts an expense transaction in category "جمعيات" and a linked GamaeyaPayments row.
  Future<int> payInstallment({
    required int gamaeyaId,
    required int monthNumber,
    DateTime? paidAt,
  });

  /// Validates and links an expense to an available gamaeya in ONE database transaction,
  /// inserting both the expense row in category "جمعيات" and the GamaeyaPayments row
  /// for the next unpaid monthNumber (1..totalMonths).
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
  });

  /// Records the one-time payout income transaction for the gamaeya.
  Future<int> receivePayout({
    required int gamaeyaId,
    DateTime? receivedAt,
  });
}
