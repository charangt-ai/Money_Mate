import '../../../../core/constants/finance_enums.dart';

/// Unified transaction history entry referencing an authoritative source record.
class TransactionEntry {
  const TransactionEntry({
    required this.id,
    required this.type,
    required this.amountPaise,
    required this.occurredAt,
    required this.paymentMethod,
    this.contactId = '',
    this.contactName = '',
    this.referenceType = '',
    this.referenceId = '',
    this.description = '',
  });

  final String id;
  final String type;
  final int amountPaise;
  final DateTime occurredAt;
  final PaymentMethod paymentMethod;
  final String contactId;
  final String contactName;
  final String referenceType;
  final String referenceId;
  final String description;

  String get typeLabel => switch (type) {
    'lending_given' => 'Money given',
    'lending_repayment' => 'Repayment received',
    'borrowing_taken' => 'Money borrowed',
    'borrowing_repayment' => 'Repayment paid',
    'customer_order' => 'Customer order',
    'customer_payment' => 'Customer payment',
    'expense' => 'Expense',
    'other_income' => 'Other income',
    _ => type,
  };

  bool get isInflow =>
      type == 'lending_repayment' ||
      type == 'borrowing_taken' ||
      type == 'customer_payment' ||
      type == 'other_income';
}
