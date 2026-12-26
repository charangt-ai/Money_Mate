import 'package:intl/intl.dart';

import '../constants/app_constants.dart';

/// Utilities for converting and formatting INR amounts stored as integer paise.
///
/// All monetary calculations must use integer paise (1 INR = 100 paise)
/// to avoid floating-point rounding errors.
class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _inNumberFormatWhole = NumberFormat.decimalPattern(
    AppConstants.currencyLocale,
  );

  /// Formats [paise] into an INR string using Indian digit grouping.
  ///
  /// Whole-rupee values omit `.00` by default unless [showDecimalsAlways] is true.
  static String formatPaise(int paise, {bool showDecimalsAlways = false}) {
    final bool isNegative = paise < 0;
    final int absPaise = paise.abs();
    final int rupees = absPaise ~/ 100;
    final int remPaise = absPaise % 100;

    final String formattedRupees = _inNumberFormatWhole.format(rupees);
    final String sign = isNegative ? '-' : '';

    if (remPaise == 0 && !showDecimalsAlways) {
      return '$sign${AppConstants.currencySymbol}$formattedRupees';
    }

    final String paiseStr = remPaise.toString().padLeft(2, '0');
    return '$sign${AppConstants.currencySymbol}$formattedRupees.$paiseStr';
  }

  /// Parses a user-entered rupee string (e.g. "10,000.50" or "500") into
  /// integer paise without floating-point arithmetic.
  ///
  /// Returns `null` if the input is invalid or negative.
  static int? parseRupeesToPaise(String raw) {
    final String cleaned = raw.trim().replaceAll(',', '').replaceAll('₹', '');
    if (cleaned.isEmpty) return null;

    final RegExp pattern = RegExp(r'^\d+(\.\d{1,2})?$');
    if (!pattern.hasMatch(cleaned)) return null;

    final List<String> parts = cleaned.split('.');
    final int? rupees = int.tryParse(parts[0]);
    if (rupees == null) return null;

    int paise = 0;
    if (parts.length == 2) {
      final String frac = parts[1].padRight(2, '0');
      paise = int.parse(frac);
    }

    return rupees * 100 + paise;
  }
}
