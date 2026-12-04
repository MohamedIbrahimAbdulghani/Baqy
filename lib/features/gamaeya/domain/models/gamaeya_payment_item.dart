class GamaeyaPaymentItem {
  const GamaeyaPaymentItem({
    required this.id,
    required this.gamaeyaId,
    required this.monthNumber,
    required this.paidAt,
    this.transactionId,
  });

  final int id;
  final int gamaeyaId;
  final int monthNumber;
  final DateTime paidAt;
  final int? transactionId;
}
