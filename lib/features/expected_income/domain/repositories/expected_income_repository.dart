import '../models/expected_income_frequency.dart';
import '../models/expected_income_plan.dart';
import '../models/expected_income_receipt.dart';
import '../models/expected_income_received_entry.dart';

abstract class ExpectedIncomeRepository {
  Stream<List<ExpectedIncomePlan>> watchAllPlans({bool includeDeleted = false});
  Stream<List<ExpectedIncomeReceipt>> watchAllReceipts();
  Stream<List<ExpectedIncomeReceivedEntry>> watchReceiptEntries();

  Future<List<ExpectedIncomePlan>> getAllPlans({bool includeDeleted = false});
  Future<List<ExpectedIncomeReceipt>> getAllReceipts();
  Future<ExpectedIncomePlan?> getPlanById(int id);

  Future<int> addPlan({
    required String name,
    required int amount,
    required ExpectedIncomeFrequency frequency,
    required DateTime firstDueDate,
    required bool reminderEnabled,
    required int reminderOffsetDays,
  });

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
  });

  /// Soft-deletes the plan so future occurrences disappear while preserving past receipts and linked income transactions.
  Future<void> softDeletePlan(int id);

  /// Records a receipt part (full or partial) and creates ONE linked income transaction
  /// (kind='income', source='expected_income') inside a single database transaction.
  /// Enforces amount > 0, amount <= remaining, and no future receivedAt dates.
  Future<int> confirmReceipt({
    required int planId,
    required DateTime dueDate,
    required int amount,
    required DateTime receivedAt,
    DateTime? nextDueDate,
  });

  /// Marks an occurrence with no parts as skipped without creating any income transaction.
  Future<int> skipOccurrence({
    required int planId,
    required DateTime dueDate,
  });

  /// Closes a partially received occurrence at its received total without creating any transaction.
  /// Final, no undo. Recurring plans advance to their next occurrence.
  Future<int> closePartialOccurrence({
    required int planId,
    required DateTime dueDate,
  });
}
