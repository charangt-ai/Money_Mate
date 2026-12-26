import 'package:flutter_test/flutter_test.dart';
import 'package:money_mate/core/utils/validators.dart';

void main() {
  group('Validators', () {
    test('email validator checks format', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('invalid-email'), isNotNull);
      expect(Validators.email('user@example.com'), isNull);
    });

    test('password validator enforces minimum length', () {
      expect(Validators.password(''), isNotNull);
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });

    test('confirmPassword checks match', () {
      expect(Validators.confirmPassword('123456', '654321'), isNotNull);
      expect(Validators.confirmPassword('123456', '123456'), isNull);
    });

    test('positiveAmount requires > 0', () {
      expect(Validators.positiveAmount(''), isNotNull);
      expect(Validators.positiveAmount('0'), isNotNull);
      expect(Validators.positiveAmount('0.00'), isNotNull);
      expect(Validators.positiveAmount('250.50'), isNull);
    });
  });
}
