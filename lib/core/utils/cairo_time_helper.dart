import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Shared helper for Africa/Cairo timezone boundaries and conversions (DST-aware).
abstract final class CairoTimeHelper {
  static bool _initialized = false;
  static tz.Location? _cairoLocation;
  static final RegExp _yearMonthRegex = RegExp(r'^\d{4}-(0[1-9]|1[0-2])$');

  /// Returns the Africa/Cairo timezone location, initializing the tz database once.
  static tz.Location get cairoLocation {
    if (!_initialized) {
      tz_data.initializeTimeZones();
      _initialized = true;
    }
    return _cairoLocation ??= tz.getLocation('Africa/Cairo');
  }

  /// Converts [dt] to its Africa/Cairo wall-clock time.
  static tz.TZDateTime toCairo(DateTime dt) {
    return tz.TZDateTime.from(dt.toUtc(), cairoLocation);
  }

  /// Returns the current instant in Africa/Cairo.
  static tz.TZDateTime nowInCairo() {
    return tz.TZDateTime.now(cairoLocation);
  }

  /// Returns the half-open UTC range `[startUtc, endUtc)` for [yearMonth]
  /// (`YYYY-MM`), starting at 00:00 Africa/Cairo on the 1st of that month
  /// and ending at 00:00 Africa/Cairo on the 1st of the following month.
  static (DateTime startUtc, DateTime endUtc) monthRangeUtc(String yearMonth) {
    if (!_yearMonthRegex.hasMatch(yearMonth)) {
      throw ArgumentError(
        'Invalid yearMonth format. Expected YYYY-MM (e.g. 2026-11).',
      );
    }
    final parts = yearMonth.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);

    final loc = cairoLocation;
    final cairoStart = tz.TZDateTime(loc, year, month, 1);
    final nextYear = month == 12 ? year + 1 : year;
    final nextMonth = month == 12 ? 1 : month + 1;
    final cairoEnd = tz.TZDateTime(loc, nextYear, nextMonth, 1);
    return (cairoStart.toUtc(), cairoEnd.toUtc());
  }

  /// Returns the half-open UTC range `[startUtc, endUtc)` for [year] in Africa/Cairo.
  static (DateTime startUtc, DateTime endUtc) yearRangeUtc(int year) {
    final loc = cairoLocation;
    final cairoStart = tz.TZDateTime(loc, year, 1, 1);
    final cairoEnd = tz.TZDateTime(loc, year + 1, 1, 1);
    return (cairoStart.toUtc(), cairoEnd.toUtc());
  }

  /// Formats [dt] as `YYYY-MM-DD` in Africa/Cairo time.
  static String formatCairoDate(DateTime dt) {
    final cairo = toCairo(dt);
    return '${cairo.year}-${cairo.month.toString().padLeft(2, '0')}-${cairo.day.toString().padLeft(2, '0')}';
  }
}
