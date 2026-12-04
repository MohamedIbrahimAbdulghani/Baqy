import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Utility extension to format numbers into Arabic-Indic digits (٠١٢٣٤٥٦٧٨٩)
extension ArabicIndicDigits on Object {
  String toArabicDigits() {
    const englishDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var result = toString();
    for (var i = 0; i < englishDigits.length; i++) {
      result = result.replaceAll(englishDigits[i], arabicDigits[i]);
    }
    return result;
  }
}

/// Helper methods for formatting currency and parsing numeric user inputs
abstract final class NumberFormatter {
  static final NumberFormat _thousands = NumberFormat('#,##0', 'en_US');

  /// Global locale tracking for numeric formatting ('ar' for Arabic-Indic digits, 'en' for Western digits)
  static String currentLocaleCode = 'ar';

  /// Formats an integer amount (in EGP) with thousands separators in English digits.
  /// Example: 10000 -> "10,000", 1000000 -> "1,000,000"
  static String formatWithCommas(int amount) {
    return _thousands.format(amount);
  }

  /// Formats an integer amount (in EGP) with thousands separators.
  /// Uses Arabic-Indic digits if locale is 'ar', or Western digits if 'en'.
  /// Example: 9000 -> "٩,٠٠٠" (ar) or "9,000" (en).
  static String formatCurrency(int amount, {bool? isArabic}) {
    final formatted = _thousands.format(amount);
    final useArabic = isArabic ?? (currentLocaleCode == 'ar');
    return useArabic ? formatted.toArabicDigits() : formatted;
  }

  /// Parses an Arabic or English digits string, removing commas and validating positive integer.
  /// Returns null if input is empty, invalid, or <= 0.
  static int? parsePositiveInteger(String input) {
    var s = input.trim();
    if (s.isEmpty) return null;

    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    const englishDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    for (var i = 0; i < arabicDigits.length; i++) {
      s = s.replaceAll(arabicDigits[i], englishDigits[i]);
    }

    s = s.replaceAll(',', '').replaceAll('،', '');
    final val = int.tryParse(s);
    if (val != null && val > 0) {
      return val;
    }
    return null;
  }
}

/// Automatically formats numbers with comma separators as the user types:
/// e.g. 10000 -> 10,000, 1000000 -> 1,000,000.
/// Preserves cursor position correctly and converts Arabic-Indic digits (٠-٩) to ASCII digits.
/// When [allowDecimal] is true, supports a single `.` decimal separator and keeps the integer part comma-grouped.
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  ThousandsSeparatorInputFormatter({this.allowDecimal = false});

  final bool allowDecimal;
  static final NumberFormat _formatter = NumberFormat('#,##0', 'en_US');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue;
    }

    // 1. Convert Arabic-Indic digits to ASCII 0-9
    var cleanText = newValue.text;
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    const englishDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    for (var i = 0; i < arabicDigits.length; i++) {
      cleanText = cleanText.replaceAll(arabicDigits[i], englishDigits[i]);
    }

    final selectionEnd = newValue.selection.end >= 0
        ? newValue.selection.end.clamp(0, cleanText.length)
        : cleanText.length;
    final textBeforeCursor = cleanText.substring(0, selectionEnd);

    if (!allowDecimal) {
      final digitsBeforeCursor =
          textBeforeCursor.replaceAll(RegExp(r'[^0-9]'), '').length;
      final digitsOnly = cleanText.replaceAll(RegExp(r'[^0-9]'), '');
      if (digitsOnly.isEmpty) {
        return const TextEditingValue(
          text: '',
          selection: TextSelection.collapsed(offset: 0),
        );
      }

      // Prevent integer overflow on huge input (> 15 digits)
      final safeDigits =
          digitsOnly.length > 15 ? digitsOnly.substring(0, 15) : digitsOnly;
      final parsed = int.tryParse(safeDigits);
      if (parsed == null) {
        return oldValue;
      }

      final formatted = _formatter.format(parsed);
      return _withCursorAfterTokens(
        formatted: formatted,
        tokensBeforeCursor: digitsBeforeCursor,
        allowDecimalDot: false,
      );
    }

    // Decimal-enabled formatting: strip commas/noise, keep at most one '.'
    final sanitized = _normalizeDecimalInput(cleanText);
    if (sanitized.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final dotIndex = sanitized.indexOf('.');
    final hasDot = dotIndex >= 0;
    final rawInt = hasDot ? sanitized.substring(0, dotIndex) : sanitized;
    final rawFrac = hasDot ? sanitized.substring(dotIndex + 1) : '';

    final safeIntDigits =
        rawInt.length > 15 ? rawInt.substring(0, 15) : rawInt;
    final parsedInt = safeIntDigits.isEmpty ? 0 : int.tryParse(safeIntDigits);
    if (parsedInt == null) {
      return oldValue;
    }

    final safeFrac = rawFrac.length > 2 ? rawFrac.substring(0, 2) : rawFrac;
    final intFormatted = _formatter.format(parsedInt);
    final formatted = hasDot ? '$intFormatted.$safeFrac' : intFormatted;

    final tokensBeforeCursor =
        _normalizeDecimalInput(textBeforeCursor).length;
    return _withCursorAfterTokens(
      formatted: formatted,
      tokensBeforeCursor: tokensBeforeCursor,
      allowDecimalDot: true,
    );
  }

  String _normalizeDecimalInput(String input) {
    final buffer = StringBuffer();
    var seenDot = false;
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) {
        buffer.write(ch);
      } else if (ch == '.' && !seenDot) {
        seenDot = true;
        buffer.write('.');
      }
    }
    return buffer.toString();
  }

  TextEditingValue _withCursorAfterTokens({
    required String formatted,
    required int tokensBeforeCursor,
    required bool allowDecimalDot,
  }) {
    var newCursorOffset = 0;
    var countedTokens = 0;
    for (var i = 0; i < formatted.length; i++) {
      if (countedTokens >= tokensBeforeCursor) {
        break;
      }
      final ch = formatted[i];
      final isDigit = ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57;
      final isToken = isDigit || (allowDecimalDot && ch == '.');
      if (isToken) {
        countedTokens++;
      }
      newCursorOffset = i + 1;
    }

    if (newCursorOffset > formatted.length) {
      newCursorOffset = formatted.length;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newCursorOffset),
    );
  }
}

