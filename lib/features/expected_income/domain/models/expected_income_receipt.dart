import 'expected_income_receipt_part.dart';

/// Domain entity representing a received, partial, or skipped occurrence of an [ExpectedIncomePlan].
class ExpectedIncomeReceipt {
  const ExpectedIncomeReceipt({
    required this.id,
    required this.planId,
    required this.dueDate,
    required this.status,
    this.receivedAmount,
    this.receivedAt,
    this.transactionId,
    this.nextDueDate,
    this.parts = const [],
  });

  final int id;
  final int planId;
  final DateTime dueDate; // UTC
  final String status; // 'received' | 'partial' | 'skipped' | 'closed'
  final int? receivedAmount; // piastres
  final DateTime? receivedAt; // UTC
  final int? transactionId;
  final DateTime? nextDueDate; // UTC optional next due date for remaining
  final List<ExpectedIncomeReceiptPart> parts;

  bool get isReceived => status == 'received';
  bool get isPartial => status == 'partial';
  bool get isSkipped => status == 'skipped';
  bool get isClosed => status == 'closed';

  /// Total received piastres across all parts, falling back to [receivedAmount] when parts are empty.
  int get totalReceivedAmount {
    if (parts.isNotEmpty) {
      return parts.fold<int>(0, (sum, p) => sum + p.amount);
    }
    return receivedAmount ?? 0;
  }

  bool isCompleteForPlan(int plannedAmount) {
    if (isSkipped) return false;
    if (isReceived || isClosed) return true;
    return totalReceivedAmount >= plannedAmount;
  }

  int remainingForPlan(int plannedAmount) {
    if (isCompleteForPlan(plannedAmount)) return 0;
    final rem = plannedAmount - totalReceivedAmount;
    return rem > 0 ? rem : 0;
  }
}
