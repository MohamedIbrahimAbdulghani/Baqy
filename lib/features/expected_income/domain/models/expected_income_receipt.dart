/// Domain entity representing a received or skipped occurrence of an [ExpectedIncomePlan].
class ExpectedIncomeReceipt {
  const ExpectedIncomeReceipt({
    required this.id,
    required this.planId,
    required this.dueDate,
    required this.status,
    this.receivedAmount,
    this.receivedAt,
    this.transactionId,
  });

  final int id;
  final int planId;
  final DateTime dueDate; // UTC
  final String status; // 'received' | 'skipped'
  final int? receivedAmount; // piastres
  final DateTime? receivedAt; // UTC
  final int? transactionId;

  bool get isReceived => status == 'received';
  bool get isSkipped => status == 'skipped';
}
