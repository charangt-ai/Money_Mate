import 'currency_formatter.dart';

/// Pure form field validators for MoneyMate.
class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String? requiredText(
    String? value, {
    String fieldName = 'This field',
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? fullName(String? value) {
    final String? base = requiredText(value, fieldName: 'Full name');
    if (base != null) return base;
    if (value!.trim().length < 2) {
      return 'Full name must be at least 2 characters';
    }
    return null;
  }

  static String? email(String? value) {
    final String? base = requiredText(value, fieldName: 'Email');
    if (base != null) return base;
    if (!_emailRegex.hasMatch(value!.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != password) {
      return 'Passwords do not match';
    }
    return null;
  }

  static String? positiveAmount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Amount is required';
    }
    final int? paise = CurrencyFormatter.parseRupeesToPaise(value);
    if (paise == null || paise <= 0) {
      return 'Enter a valid amount greater than zero';
    }
    return null;
  }
}
