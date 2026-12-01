import 'dart:math' as math;
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/expected_income_frequency.dart';
import '../models/expected_income_plan.dart';
import '../models/expected_income_receipt.dart';
import '../models/expected_income_received_entry.dart';
import '../models/expected_income_upcoming_item.dart';
import '../models/expected_income_year_summary.dart';

/// Pure Dart calculator for expected income occurrences, overdue status,
/// year summaries, and notification moments in Africa/Cairo local time.
abstract final class ExpectedIncomeCalculator {
  static bool _tzInitialized = false;
  static tz.Location? _cairoLocation;

  static tz.Location get cairoLocation {
    if (!_tzInitialized) {
      tz_data.initializeTimeZones();
      _tzInitialized = true;
    }
    return _cairoLocation ??= tz.getLocation('Africa/Cairo');
  }

  /// Returns the current instant in Cairo time.
  static tz.TZDateTime nowInCairo([DateTime? now]) {
    final loc = cairoLocation;
    if (now == null) {
      return tz.TZDateTime.now(loc);
    }
    if (now.isUtc || now is tz.TZDateTime) {
      return tz.TZDateTime.from(now, loc);
    }
    return tz.TZDateTime(
      loc,
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
      now.second,
    );
  }

  /// Extracts a canonical UTC calendar date (year, month, day) by Africa/Cairo local time.
  static DateTime toCairoCalendarDate(DateTime dt) {
    if (dt.isUtc || dt is tz.TZDateTime) {
      final cairoDt = tz.TZDateTime.from(dt, cairoLocation);
      return DateTime.utc(cairoDt.year, cairoDt.month, cairoDt.day);
    }
    return DateTime.utc(dt.year, dt.month, dt.day);
  }

  /// Converts a calendar date (year, month, day) in Cairo local time to its UTC midnight instant.
  static DateTime cairoDateToUtc(int year, int month, int day) {
    return tz.TZDateTime(cairoLocation, year, month, day, 0, 0, 0).toUtc();
  }

  /// Returns true if [dueDate] falls in the current Cairo calendar month or an earlier month.
  static bool isDueInCurrentOrPastCairoMonth(
    DateTime dueDate, {
    DateTime? now,
  }) {
    final cairoNow = nowInCairo(now);
    final calDue = toCairoCalendarDate(dueDate);
    return calDue.year < cairoNow.year ||
        (calDue.year == cairoNow.year && calDue.month <= cairoNow.month);
  }

  /// The Cairo calendar year in which [plan] was created.
  /// Occurrences are never computed before Jan 1 of this year.
  static int planStartYear(ExpectedIncomePlan plan) {
    return toCairoCalendarDate(plan.createdAt).year;
  }

  /// Computes the smallest non-negative occurrence index for [plan] whose year >= [minYear].
  static int firstIndexAtOrAfterYear(ExpectedIncomePlan plan, int minYear) {
    if (plan.frequency == ExpectedIncomeFrequency.once) {
      return 0;
    }
    final anchor = toCairoCalendarDate(plan.firstDueDate);
    if (anchor.year >= minYear) return 0;

    final stepMonths = plan.frequency.stepMonths!;
    final monthsNeeded = (minYear - anchor.year) * 12 - (anchor.month - 1);
    if (monthsNeeded <= 0) return 0;
    return (monthsNeeded + stepMonths - 1) ~/ stepMonths;
  }

  /// Computes the [index]-th occurrence (0-based) for [plan] as a canonical UTC calendar date.
  /// Clamps day-of-month (e.g., 31st -> 28/29 Feb, 30 Apr) without drifting subsequent months.
  static DateTime occurrenceAtIndex(ExpectedIncomePlan plan, int index) {
    if (index < 0) {
      throw ArgumentError('Occurrence index cannot be negative');
    }
    final anchor = toCairoCalendarDate(plan.firstDueDate);
    if (plan.frequency == ExpectedIncomeFrequency.once) {
      if (index > 0) {
        throw RangeError('One-time plan has only occurrence index 0');
      }
      return anchor;
    }

    final stepMonths = plan.frequency.stepMonths!;
    final totalMonths = (anchor.month - 1) + index * stepMonths;
    final targetYear = anchor.year + (totalMonths ~/ 12);
    final targetMonth = (totalMonths % 12) + 1;
    final daysInMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final targetDay = anchor.day > daysInMonth ? daysInMonth : anchor.day;

    return DateTime.utc(targetYear, targetMonth, targetDay);
  }

  /// Computes the earliest occurrence date of [plan] at or after Jan 1 of [plan]'s creation year
  /// that has no receipt record.
  /// Returns null if the plan is soft-deleted or all valid occurrences have receipts.
  static DateTime? calculateNextDueDate({
    required ExpectedIncomePlan plan,
    required List<ExpectedIncomeReceipt> planReceipts,
    int maxOccurrences = 1200,
  }) {
    if (plan.isDeleted) return null;

    final minYear = planStartYear(plan);
    final handledDates = <DateTime>{
      for (final receipt in planReceipts) toCairoCalendarDate(receipt.dueDate),
    };

    if (plan.frequency == ExpectedIncomeFrequency.once) {
      final occ = occurrenceAtIndex(plan, 0);
      if (occ.year < minYear) return null;
      return handledDates.contains(occ) ? null : occ;
    }

    final startIndex = firstIndexAtOrAfterYear(plan, minYear);
    for (var i = startIndex; i < startIndex + maxOccurrences; i++) {
      final occ = occurrenceAtIndex(plan, i);
      if (occ.year >= minYear && !handledDates.contains(occ)) {
        return occ;
      }
    }
    return null;
  }

  /// Builds the upcoming/overdue unreceived list for [targetYear] (defaults to current Cairo year).
  /// Strictly ONE earliest unreceived occurrence per active plan, and ONLY for [targetYear].
  /// Returns empty for past archive years (read-only).
  static List<ExpectedIncomeUpcomingItem> buildUpcomingList({
    required List<ExpectedIncomePlan> plans,
    required List<ExpectedIncomeReceipt> receipts,
    int? targetYear,
    DateTime? now,
  }) {
    final cairoNow = nowInCairo(now);
    final effectiveYear = targetYear ?? cairoNow.year;
    if (effectiveYear < cairoNow.year || effectiveYear > cairoNow.year) {
      return const [];
    }

    final today = DateTime.utc(cairoNow.year, cairoNow.month, cairoNow.day);

    final receiptsByPlan = <int, List<ExpectedIncomeReceipt>>{};
    for (final r in receipts) {
      receiptsByPlan.putIfAbsent(r.planId, () => []).add(r);
    }

    final items = <ExpectedIncomeUpcomingItem>[];
    for (final plan in plans) {
      if (plan.isDeleted) continue;
      final planReceipts = receiptsByPlan[plan.id] ?? const [];
      final nextDue = calculateNextDueDate(
        plan: plan,
        planReceipts: planReceipts,
      );
      if (nextDue == null || nextDue.year != effectiveYear) continue;

      final overdueDays = today.difference(nextDue).inDays;
      final canReceive = isDueInCurrentOrPastCairoMonth(nextDue, now: now);
      items.add(
        ExpectedIncomeUpcomingItem(
          plan: plan,
          dueDate: nextDue,
          overdueDays: overdueDays,
          canReceive: canReceive,
        ),
      );
    }

    items.sort((a, b) {
      final dateCmp = a.dueDate.compareTo(b.dueDate);
      if (dateCmp != 0) return dateCmp;
      return a.plan.id.compareTo(b.plan.id);
    });

    return items;
  }

  /// Returns ascending sorted years that are valid to navigate to:
  /// earlier years (< currentCairoYear) that actually have a receipt or skipped record,
  /// plus [currentCairoYear] itself. Never includes future years.
  static List<int> availableYears({
    required List<ExpectedIncomeReceipt> receipts,
    DateTime? now,
  }) {
    final currentYear = nowInCairo(now).year;
    final years = <int>{currentYear};

    for (final r in receipts) {
      final effectiveDate = r.isReceived
          ? toCairoCalendarDate(r.receivedAt ?? r.dueDate)
          : toCairoCalendarDate(r.dueDate);
      if (effectiveDate.year < currentYear) {
        years.add(effectiveDate.year);
      }
    }

    final sorted = years.toList()..sort();
    return sorted;
  }

  /// Filters [entries] (received or skipped) belonging to [year] in Cairo local time.
  static List<ExpectedIncomeReceivedEntry> entriesForYear({
    required int year,
    required List<ExpectedIncomeReceivedEntry> entries,
  }) {
    return entries.where((e) {
      final effectiveDate = e.receipt.isReceived
          ? toCairoCalendarDate(e.receipt.receivedAt ?? e.receipt.dueDate)
          : toCairoCalendarDate(e.receipt.dueDate);
      return effectiveDate.year == year;
    }).toList();
  }

  /// Computes the 12-month summary and year total for [year] by Cairo local time.
  /// - Active plans contribute planned amounts for unreceipted occurrences in [year],
  ///   never before [planStartYear(plan)].
  /// - Received receipts contribute their actual [receivedAmount] in the Cairo month of [receivedAt]
  ///   (or [dueDate] if [receivedAt] is null), without duplicating the planned occurrence.
  /// - Skipped receipts contribute 0 and suppress the planned occurrence.
  static ExpectedIncomeYearSummary calculateYearSummary({
    required int year,
    required List<ExpectedIncomePlan> plans,
    required List<ExpectedIncomeReceipt> receipts,
  }) {
    final monthly = List<int>.filled(12, 0);
    final activeSourcePlanIds = <int>{};
    final activePlanIds = <int>{
      for (final p in plans)
        if (!p.isDeleted) p.id,
    };

    final receiptKeys = <(int, DateTime)>{};
    for (final r in receipts) {
      receiptKeys.add((r.planId, toCairoCalendarDate(r.dueDate)));
    }

    // 1. Add planned amounts for active plans' unreceipted occurrences in [year]
    for (final plan in plans) {
      if (plan.isDeleted) continue;
      final minYear = planStartYear(plan);
      if (year < minYear) continue;

      if (plan.frequency == ExpectedIncomeFrequency.once) {
        final occ = occurrenceAtIndex(plan, 0);
        if (occ.year == year && !receiptKeys.contains((plan.id, occ))) {
          monthly[occ.month - 1] += plan.amount;
          activeSourcePlanIds.add(plan.id);
        }
        continue;
      }

      final startIndex = firstIndexAtOrAfterYear(plan, math.max(year, minYear));
      for (var i = startIndex; i < startIndex + 24; i++) {
        final occ = occurrenceAtIndex(plan, i);
        if (occ.year > year) break;
        if (occ.year == year && !receiptKeys.contains((plan.id, occ))) {
          monthly[occ.month - 1] += plan.amount;
          activeSourcePlanIds.add(plan.id);
        }
      }
    }

    // 2. Add actual received amounts in Cairo local time (including receipts from deleted plans)
    for (final r in receipts) {
      if (!r.isReceived || r.receivedAmount == null) continue;
      final effectiveDate = toCairoCalendarDate(r.receivedAt ?? r.dueDate);
      if (effectiveDate.year == year) {
        monthly[effectiveDate.month - 1] += r.receivedAmount!;
        if (activePlanIds.contains(r.planId)) {
          activeSourcePlanIds.add(r.planId);
        }
      }
    }

    final total = monthly.fold<int>(0, (sum, value) => sum + value);
    return ExpectedIncomeYearSummary(
      year: year,
      totalExpectedPiastres: total,
      monthlyTotalsPiastres: monthly,
      sourcesCount: activeSourcePlanIds.length,
    );
  }

  /// Calculates the next local notification schedule (09:00 Africa/Cairo on dueDate - offsetDays)
  /// for [plan], skipping occurrences before [planStartYear(plan)] or already receipted.
  static ({DateTime notificationMoment, DateTime occurrenceDueDate})?
      calculateNotificationSchedule({
    required ExpectedIncomePlan plan,
    required List<ExpectedIncomeReceipt> planReceipts,
    DateTime? now,
    bool allowCatchupToday = false,
  }) {
    if (plan.isDeleted || !plan.reminderEnabled) return null;

    final cairoNow = nowInCairo(now);
    final refWallClock = DateTime(
      cairoNow.year,
      cairoNow.month,
      cairoNow.day,
      cairoNow.hour,
      cairoNow.minute,
      cairoNow.second,
    );
    final refDay = DateTime(cairoNow.year, cairoNow.month, cairoNow.day);
    final minYear = planStartYear(plan);

    final handledDates = <DateTime>{
      for (final r in planReceipts) toCairoCalendarDate(r.dueDate),
    };

    if (plan.frequency == ExpectedIncomeFrequency.once) {
      final occUtc = occurrenceAtIndex(plan, 0);
      if (occUtc.year < minYear || handledDates.contains(occUtc)) return null;
      return _checkNotificationWindow(
        occUtc: occUtc,
        offsetDays: plan.reminderOffsetDays,
        refWallClock: refWallClock,
        refDay: refDay,
        allowCatchupToday: allowCatchupToday,
      );
    }

    final startIndex = firstIndexAtOrAfterYear(plan, minYear);
    for (var i = startIndex; i < startIndex + 1200; i++) {
      final occUtc = occurrenceAtIndex(plan, i);
      if (occUtc.year < minYear || handledDates.contains(occUtc)) continue;

      final match = _checkNotificationWindow(
        occUtc: occUtc,
        offsetDays: plan.reminderOffsetDays,
        refWallClock: refWallClock,
        refDay: refDay,
        allowCatchupToday: allowCatchupToday,
      );
      if (match != null) return match;
    }

    return null;
  }

  static ({DateTime notificationMoment, DateTime occurrenceDueDate})?
      _checkNotificationWindow({
    required DateTime occUtc,
    required int offsetDays,
    required DateTime refWallClock,
    required DateTime refDay,
    required bool allowCatchupToday,
  }) {
    final dueWall = DateTime(occUtc.year, occUtc.month, occUtc.day);
    final notifDay = dueWall.subtract(Duration(days: offsetDays));
    final notifMoment = DateTime(
      notifDay.year,
      notifDay.month,
      notifDay.day,
      9,
      0,
      0,
    );

    if (notifMoment.isAfter(refWallClock)) {
      return (
        notificationMoment: notifMoment,
        occurrenceDueDate: dueWall,
      );
    }

    if (allowCatchupToday &&
        !refDay.isBefore(notifDay) &&
        !refDay.isAfter(dueWall)) {
      return (
        notificationMoment: refWallClock.add(const Duration(seconds: 3)),
        occurrenceDueDate: dueWall,
      );
    }

    return null;
  }
}
