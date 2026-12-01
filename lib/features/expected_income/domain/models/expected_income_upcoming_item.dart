import 'expected_income_plan.dart';

/// Represents the earliest unreceived occurrence of an active [ExpectedIncomePlan].
class ExpectedIncomeUpcomingItem {
  const ExpectedIncomeUpcomingItem({
    required this.plan,
    required this.dueDate,
    required this.overdueDays,
    required this.canReceive,
  });

  final ExpectedIncomePlan plan;

  /// Canonical UTC calendar date (year, month, day in Cairo local time).
  final DateTime dueDate;

  /// Positive if overdue by N days, 0 if due today, negative if due in future.
  final int overdueDays;

  /// True only when [dueDate] is in the current Cairo month or an earlier month (overdue).
  final bool canReceive;

  bool get isOverdue => overdueDays > 0;
  bool get isDueToday => overdueDays == 0;
  int get daysUntilDue => -overdueDays;
}
