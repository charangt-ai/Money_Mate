import '../../../../core/constants/finance_enums.dart';

/// Income not already represented by a customer payment or loan repayment.
class IncomeRecord {
  const IncomeRecord({
    required this.id,
    required this.amountPaise,
    required this.source,
    required this.receivedAt,
    required this.paymentMethod,
    this.description = '',
    this.createdAt,
  });

  final String id;
  final int amountPaise;
  final String source;
  final DateTime receivedAt;
  final PaymentMethod paymentMethod;
  final String description;
  final DateTime? createdAt;
}
