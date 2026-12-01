import 'expected_income_frequency.dart';

/// Domain entity representing a planned expected income source.
class ExpectedIncomePlan {
  const ExpectedIncomePlan({
    required this.id,
    required this.name,
    required this.amount,
    required this.frequency,
    required this.firstDueDate,
    required this.reminderEnabled,
    required this.reminderOffsetDays,
    required this.createdAt,
    this.deletedAt,
  });

  final int id;
  final String name;
  final int amount; // piastres
  final ExpectedIncomeFrequency frequency;
  final DateTime firstDueDate; // UTC
  final bool reminderEnabled;
  final int reminderOffsetDays; // 0, 1, or 3
  final DateTime createdAt; // UTC
  final DateTime? deletedAt; // UTC

  int get amountEgp => amount ~/ 100;

  bool get isDeleted => deletedAt != null;

  ExpectedIncomePlan copyWith({
    int? id,
    String? name,
    int? amount,
    ExpectedIncomeFrequency? frequency,
    DateTime? firstDueDate,
    bool? reminderEnabled,
    int? reminderOffsetDays,
    DateTime? createdAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return ExpectedIncomePlan(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      frequency: frequency ?? this.frequency,
      firstDueDate: firstDueDate ?? this.firstDueDate,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderOffsetDays: reminderOffsetDays ?? this.reminderOffsetDays,
      createdAt: createdAt ?? this.createdAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }
}
