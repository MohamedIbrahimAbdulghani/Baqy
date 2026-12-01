import 'expected_income_receipt.dart';

/// Represents a received or skipped expected income occurrence paired with its plan info.
class ExpectedIncomeReceivedEntry {
  const ExpectedIncomeReceivedEntry({
    required this.receipt,
    required this.planName,
    this.plannedAmount = 0,
  });

  final ExpectedIncomeReceipt receipt;
  final String planName;
  final int plannedAmount;
}
