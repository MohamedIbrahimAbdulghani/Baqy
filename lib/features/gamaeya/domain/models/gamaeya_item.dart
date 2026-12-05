import '../utils/gamaeya_notification_calculator.dart';

class GamaeyaItem {
  const GamaeyaItem({
    required this.id,
    required this.name,
    required this.monthlyAmount,
    required this.totalMonths,
    required this.payoutTurn,
    required this.startDate,
    required this.payoutAmount,
    required this.createdAt,
    this.paidCount = 0,
    this.totalRefundedAmount = 0.0,
    this.payoutTransactionId,
    this.hasReceivedPayout = false,
    this.cancelledAt,
    this.reminderEnabled = true,
    this.reminderOffsetDays = 1,
  });

  final int id;
  final String name;
  final double monthlyAmount;
  final int totalMonths;
  final int payoutTurn; // 1..totalMonths
  final DateTime startDate;
  final double payoutAmount;
  final DateTime createdAt;
  final int paidCount;
  final double totalRefundedAmount;
  final int? payoutTransactionId;
  final bool hasReceivedPayout;
  final DateTime? cancelledAt;
  final bool reminderEnabled;
  final int reminderOffsetDays; // 0, 1, or 3 days before payout date

  int get remainingMonths {
    final diff = totalMonths - paidCount;
    return diff > 0 ? diff : 0;
  }

  double get remainingToPay => remainingMonths * monthlyAmount;

  bool get isCompleted => totalMonths > 0 && paidCount >= totalMonths;

  bool get isFullySettled => isCompleted && hasReceivedPayout;

  bool get hasUnpaidInstallmentsAfterPayout =>
      hasReceivedPayout && remainingMonths > 0;

  bool get isCancelled => cancelledAt != null;

  bool get canCancel => !isCancelled && !hasReceivedPayout;

  bool get canDelete => paidCount == 0 && !hasReceivedPayout;

  double get totalPaidAmount => paidCount * monthlyAmount;

  int get totalPaidPiastres => paidCount * (monthlyAmount * 100).round();

  int get totalRefundedPiastres => (totalRefundedAmount * 100).round();

  int get refundableRemainingPiastres {
    final diff = totalPaidPiastres - totalRefundedPiastres;
    return diff > 0 ? diff : 0;
  }

  double get refundableRemaining => refundableRemainingPiastres / 100.0;

  bool get hasRefundableRemaining =>
      isCancelled && !hasReceivedPayout && refundableRemainingPiastres > 0;

  double get progress {
    if (totalMonths <= 0) return 0.0;
    return (paidCount / totalMonths).clamp(0.0, 1.0);
  }

  /// Computes the calendar (year, month) for a 1-based [monthNumber]
  /// as `startDate + (monthNumber - 1) months`, safely avoiding day-overflow.
  ({int year, int month}) monthYearForTurn(int monthNumber) {
    final totalMonthIndex =
        (startDate.year * 12 + (startDate.month - 1)) + (monthNumber - 1);
    return (
      year: totalMonthIndex ~/ 12,
      month: (totalMonthIndex % 12) + 1,
    );
  }

  /// Calendar (year, month) when the gamaeya ends:
  /// `startDate + totalMonths - 1` months.
  ({int year, int month}) get endMonthYear => monthYearForTurn(totalMonths);

  DateTime get endDate {
    final my = endMonthYear;
    return DateTime.utc(my.year, my.month, 1);
  }

  /// Calendar (year, month) when the user receives the payout:
  /// `startDate + payoutTurn - 1` months.
  ({int year, int month}) get payoutMonthYear => monthYearForTurn(payoutTurn);

  DateTime get payoutDate {
    final my = payoutMonthYear;
    return DateTime.utc(my.year, my.month, 1);
  }

  /// Exact calendar date for the payout turn (`startDate + payoutTurn - 1` months, clamped to month-end).
  DateTime get payoutDueDate => GamaeyaNotificationCalculator.calculatePayoutDueDate(
        startDate: startDate,
        payoutTurn: payoutTurn,
      );

  static int monthIndex(int year, int month) => year * 12 + (month - 1);

  /// Whether [monthNumber]'s calendar month has started relative to [nowCairo].
  bool isInstallmentDue(int monthNumber, {required DateTime nowCairo}) {
    final due = monthYearForTurn(monthNumber);
    return monthIndex(nowCairo.year, nowCairo.month) >=
        monthIndex(due.year, due.month);
  }

  /// Whether the scheduled payout month has arrived relative to [nowCairo].
  bool isPayoutDue({required DateTime nowCairo}) {
    final due = payoutMonthYear;
    return monthIndex(nowCairo.year, nowCairo.month) >=
        monthIndex(due.year, due.month);
  }

  GamaeyaItem copyWith({
    int? id,
    String? name,
    double? monthlyAmount,
    int? totalMonths,
    int? payoutTurn,
    DateTime? startDate,
    double? payoutAmount,
    DateTime? createdAt,
    int? paidCount,
    double? totalRefundedAmount,
    int? payoutTransactionId,
    bool? hasReceivedPayout,
    DateTime? cancelledAt,
    bool? reminderEnabled,
    int? reminderOffsetDays,
  }) {
    return GamaeyaItem(
      id: id ?? this.id,
      name: name ?? this.name,
      monthlyAmount: monthlyAmount ?? this.monthlyAmount,
      totalMonths: totalMonths ?? this.totalMonths,
      payoutTurn: payoutTurn ?? this.payoutTurn,
      startDate: startDate ?? this.startDate,
      payoutAmount: payoutAmount ?? this.payoutAmount,
      createdAt: createdAt ?? this.createdAt,
      paidCount: paidCount ?? this.paidCount,
      totalRefundedAmount: totalRefundedAmount ?? this.totalRefundedAmount,
      payoutTransactionId: payoutTransactionId ?? this.payoutTransactionId,
      hasReceivedPayout: hasReceivedPayout ?? this.hasReceivedPayout,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderOffsetDays: reminderOffsetDays ?? this.reminderOffsetDays,
    );
  }
}
