import '../../../../core/utils/arabic_date_helper.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../l10n/app_localizations.dart';

abstract final class GamaeyaFormatHelper {
  static String formatPlainInt(int value, {required bool isArabic}) {
    return isArabic ? value.toArabicDigits() : value.toString();
  }

  static String formatAmount(double amount, {required bool isArabic}) {
    final rounded = amount.roundToDouble();
    if ((amount - rounded).abs() < 0.001) {
      return NumberFormatter.formatCurrency(rounded.toInt(), isArabic: isArabic);
    }
    final intPart = amount.truncate();
    final intFormatted =
        NumberFormatter.formatCurrency(intPart, isArabic: isArabic);
    final rawFixed = amount.toStringAsFixed(2);
    final dotIndex = rawFixed.indexOf('.');
    var frac = dotIndex >= 0 ? rawFixed.substring(dotIndex + 1) : '';
    frac = frac.replaceFirst(RegExp(r'0+$'), '');
    if (frac.isEmpty) {
      return intFormatted;
    }
    final formattedFrac = isArabic ? frac.toArabicDigits() : frac;
    return '$intFormatted.$formattedFrac';
  }

  static String formatInputAmount(double amount) {
    final rounded = amount.roundToDouble();
    if ((amount - rounded).abs() < 0.001) {
      return NumberFormatter.formatWithCommas(rounded.toInt());
    }
    final intPart = amount.truncate();
    final intFormatted = NumberFormatter.formatWithCommas(intPart);
    final rawFixed = amount.toStringAsFixed(2);
    final dotIndex = rawFixed.indexOf('.');
    var frac = dotIndex >= 0 ? rawFixed.substring(dotIndex + 1) : '';
    frac = frac.replaceFirst(RegExp(r'0+$'), '');
    if (frac.isEmpty) {
      return intFormatted;
    }
    return '$intFormatted.$frac';
  }

  static double? parsePositiveDouble(String input) {
    var s = input.trim();
    if (s.isEmpty) return null;

    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    const englishDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    for (var i = 0; i < arabicDigits.length; i++) {
      s = s.replaceAll(arabicDigits[i], englishDigits[i]);
    }
    s = s.replaceAll(',', '').replaceAll('،', '');
    final val = double.tryParse(s);
    if (val != null && !val.isNaN && !val.isInfinite && val > 0) {
      return val;
    }
    return null;
  }

  static String getLocalizedMonthName(
    int month,
    AppLocalizations? l10n, {
    required bool isArabic,
  }) {
    if (isArabic || l10n == null) {
      return ArabicDateHelper.getMonthName(month);
    }
    switch (month) {
      case 1:
        return l10n.monthJan;
      case 2:
        return l10n.monthFeb;
      case 3:
        return l10n.monthMar;
      case 4:
        return l10n.monthApr;
      case 5:
        return l10n.monthMay;
      case 6:
        return l10n.monthJun;
      case 7:
        return l10n.monthJul;
      case 8:
        return l10n.monthAug;
      case 9:
        return l10n.monthSep;
      case 10:
        return l10n.monthOct;
      case 11:
        return l10n.monthNov;
      case 12:
        return l10n.monthDec;
      default:
        return '';
    }
  }

  static String formatMonthYear(
    int year,
    int month,
    AppLocalizations? l10n, {
    required bool isArabic,
  }) {
    final monthName = getLocalizedMonthName(month, l10n, isArabic: isArabic);
    final yearText = formatPlainInt(year, isArabic: isArabic);
    return '$monthName $yearText';
  }

  static String formatFullDate(
    DateTime date,
    AppLocalizations? l10n, {
    required bool isArabic,
  }) {
    final dayText = formatPlainInt(date.day, isArabic: isArabic);
    final monthName =
        getLocalizedMonthName(date.month, l10n, isArabic: isArabic);
    final yearText = formatPlainInt(date.year, isArabic: isArabic);
    return '$dayText $monthName $yearText';
  }
}
