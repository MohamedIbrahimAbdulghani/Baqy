import '../models/gamaeya_item.dart';

/// Pure-Dart calculator for Gamaeya payout reminder scheduling in Africa/Cairo local calendar.
abstract final class GamaeyaNotificationCalculator {
  static int _daysInMonth(int year, int month) {
    if (month == 12) return 31;
    return DateTime.utc(year, month + 1, 0).day;
  }

  /// Calculates the exact payout calendar date in UTC for [startDate] and [payoutTurn],
  /// safely clamping day-of-month (e.g. Jan 31 + 1 month -> Feb 28/29).
  static DateTime calculatePayoutDueDate({
    required DateTime startDate,
    required int payoutTurn,
  }) {
    final utcStart = startDate.toUtc();
    final totalMonthIndex =
        (utcStart.year * 12 + (utcStart.month - 1)) + (payoutTurn - 1);
    final targetYear = totalMonthIndex ~/ 12;
    final targetMonth = (totalMonthIndex % 12) + 1;
    final maxDay = _daysInMonth(targetYear, targetMonth);
    final clampedDay = utcStart.day <= maxDay ? utcStart.day : maxDay;
    return DateTime.utc(targetYear, targetMonth, clampedDay);
  }

  /// Calculates the local notification moment (09:00 Africa/Cairo on `payoutDueDate - reminderOffsetDays`)
  /// for [gamaeya]. Returns null if payout is already received, reminder is disabled, or the trigger window has passed.
  static DateTime? calculatePayoutNotificationMoment({
    required GamaeyaItem gamaeya,
    DateTime? now,
    bool allowCatchupToday = false,
  }) {
    if (gamaeya.hasReceivedPayout || !gamaeya.reminderEnabled) {
      return null;
    }

    final ref = now ?? DateTime.now();
    final refWallClock = DateTime(
      ref.year,
      ref.month,
      ref.day,
      ref.hour,
      ref.minute,
      ref.second,
    );
    final refDay = DateTime(ref.year, ref.month, ref.day);

    final dueUtc = calculatePayoutDueDate(
      startDate: gamaeya.startDate,
      payoutTurn: gamaeya.payoutTurn,
    );
    final dueWall = DateTime(dueUtc.year, dueUtc.month, dueUtc.day);
    final safeOffset = gamaeya.reminderOffsetDays < 0
        ? 0
        : gamaeya.reminderOffsetDays;
    final notifDay = dueWall.subtract(Duration(days: safeOffset));
    final notifMoment = DateTime(
      notifDay.year,
      notifDay.month,
      notifDay.day,
      9,
      0,
      0,
    );

    if (notifMoment.isAfter(refWallClock)) {
      return notifMoment;
    }

    if (allowCatchupToday &&
        !refDay.isBefore(notifDay) &&
        !refDay.isAfter(dueWall)) {
      return refWallClock.add(const Duration(seconds: 3));
    }

    return null;
  }
}
