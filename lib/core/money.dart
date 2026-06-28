import 'package:intl/intl.dart';

/// Money is stored everywhere as [int] cents to avoid floating-point rounding
/// errors (spec 6.3). This helper formats/parses cents for display & input.
class Money {
  Money._();

  static String currencySymbol = '€';
  static String locale = 'de_DE';

  /// Format cents as a localized currency string, e.g. 143988 -> "1.439,88 €".
  static String format(int cents, {bool withSymbol = true}) {
    final value = cents / 100.0;
    final f = NumberFormat.currency(
      locale: locale,
      symbol: withSymbol ? currencySymbol : '',
      decimalDigits: 2,
    );
    return f.format(value).trim();
  }

  /// Signed format: prefixes + for income-style positive amounts.
  static String formatSigned(int cents) {
    final sign = cents > 0 ? '+' : '';
    return '$sign${format(cents)}';
  }

  /// Parse a user-typed amount into cents. Handles both German ("1.000,00",
  /// "12,50") and dot-decimal ("12.50") input. If a comma is present it is the
  /// decimal separator and dots are thousands separators; otherwise a lone dot
  /// is treated as the decimal separator.
  static int parseToCents(String input) {
    var s = input.replaceAll(currencySymbol, '').replaceAll(RegExp(r'\s'), '');
    if (s.contains(',')) {
      s = s.replaceAll('.', '').replaceAll(',', '.');
    }
    final value = double.tryParse(s) ?? 0;
    return (value * 100).round();
  }
}
