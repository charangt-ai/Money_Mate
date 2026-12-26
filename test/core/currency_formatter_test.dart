import 'package:flutter_test/flutter_test.dart';
import 'package:money_mate/core/utils/currency_formatter.dart';

void main() {
  group('CurrencyFormatter.formatPaise', () {
    test('formats whole rupees with Indian grouping and no trailing .00', () {
      expect(CurrencyFormatter.formatPaise(0), '₹0');
      expect(CurrencyFormatter.formatPaise(20000), '₹200');
      expect(CurrencyFormatter.formatPaise(500000), '₹5,000');
      expect(CurrencyFormatter.formatPaise(1000000), '₹10,000');
      expect(CurrencyFormatter.formatPaise(12500000), '₹1,25,000');
    });

    test('formats fractional paise accurately', () {
      expect(CurrencyFormatter.formatPaise(10050), '₹100.50');
      expect(CurrencyFormatter.formatPaise(10005), '₹100.05');
      expect(
        CurrencyFormatter.formatPaise(100000, showDecimalsAlways: true),
        '₹1,000.00',
      );
    });

    test('formats negative amounts', () {
      expect(CurrencyFormatter.formatPaise(-50000), '-₹500');
      expect(CurrencyFormatter.formatPaise(-12550), '-₹125.50');
    });
  });

  group('CurrencyFormatter.parseRupeesToPaise', () {
    test('parses valid rupee strings to integer paise', () {
      expect(CurrencyFormatter.parseRupeesToPaise('10000'), 1000000);
      expect(CurrencyFormatter.parseRupeesToPaise('10,000'), 1000000);
      expect(CurrencyFormatter.parseRupeesToPaise('₹5,000.50'), 500050);
      expect(CurrencyFormatter.parseRupeesToPaise('200.5'), 20050);
      expect(CurrencyFormatter.parseRupeesToPaise('0.05'), 5);
    });

    test('rejects invalid inputs', () {
      expect(CurrencyFormatter.parseRupeesToPaise(''), isNull);
      expect(CurrencyFormatter.parseRupeesToPaise('-100'), isNull);
      expect(CurrencyFormatter.parseRupeesToPaise('10.123'), isNull);
      expect(CurrencyFormatter.parseRupeesToPaise('abc'), isNull);
    });
  });
}
