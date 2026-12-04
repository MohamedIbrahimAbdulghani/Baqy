import 'expected_income_plan.dart';
import 'expected_income_receipt_part.dart';

/// Represents the earliest uncompleted occurrence of an active [ExpectedIncomePlan].
class ExpectedIncomeUpcomingItem {
  const ExpectedIncomeUpcomingItem({
    required this.plan,
    required this.dueDate,
    required this.overdueDays,
    required this.canReceive,
    this.receivedAmount = 0,
    this.remainingDueDate,
    this.parts = const [],
  });

  final ExpectedIncomePlan plan;

  /// Canonical UTC calendar date (year, month, day in Cairo local time).
  final DateTime dueDate;

  /// Positive if overdue by N days, 0 if due today, negative if due in future.
  final int overdueDays;

  /// True only when [dueDate] is in the current Cairo month or an earlier month (overdue).
  final bool canReceive;

  /// Total piastres received so far for this occurrence (0 if no parts yet).
  final int receivedAmount;

  /// Optional canonical UTC date for receiving the remaining amount.
  final DateTime? remainingDueDate;

  /// Individual receipt parts recorded so far for this occurrence.
  final List<ExpectedIncomeReceiptPart> parts;

  int get remainingAmount {
    final rem = plan.amount - receivedAmount;
    return rem > 0 ? rem : 0;
  }

  int get remainingEgp => remainingAmount ~/ 100;
  int get receivedEgp => receivedAmount ~/ 100;
  bool get hasPartialReceipts => parts.isNotEmpty && remainingAmount > 0;

  bool get isOverdue => overdueDays > 0;
  bool get isDueToday => overdueDays == 0;
  int get daysUntilDue => -overdueDays;
}
