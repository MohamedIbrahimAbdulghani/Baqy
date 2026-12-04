/// Domain entity representing a single received part of an expected income occurrence.
class ExpectedIncomeReceiptPart {
  const ExpectedIncomeReceiptPart({
    required this.id,
    required this.receiptId,
    required this.amount,
    required this.receivedAt,
    this.transactionId,
  });

  final int id;
  final int receiptId;
  final int amount; // piastres
  final DateTime receivedAt; // UTC
  final int? transactionId;

  int get amountEgp => amount ~/ 100;
}
