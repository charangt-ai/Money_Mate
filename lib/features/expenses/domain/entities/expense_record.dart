import '../../../../core/constants/finance_enums.dart';

class ExpenseCategory {
  const ExpenseCategory({
    required this.id,
    required this.name,
    this.isActive = true,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final bool isActive;
  final bool isDefault;

  static const List<ExpenseCategory> defaults = <ExpenseCategory>[
    ExpenseCategory(id: 'food', name: 'Food', isDefault: true),
    ExpenseCategory(id: 'transport', name: 'Transport', isDefault: true),
    ExpenseCategory(id: 'shopping', name: 'Shopping', isDefault: true),
    ExpenseCategory(id: 'rent', name: 'Rent', isDefault: true),
    ExpenseCategory(id: 'bills', name: 'Bills', isDefault: true),
    ExpenseCategory(id: 'health', name: 'Health', isDefault: true),
    ExpenseCategory(id: 'education', name: 'Education', isDefault: true),
    ExpenseCategory(id: 'travel', name: 'Travel', isDefault: true),
    ExpenseCategory(
      id: 'entertainment',
      name: 'Entertainment',
      isDefault: true,
    ),
    ExpenseCategory(id: 'other', name: 'Other', isDefault: true),
  ];
}

class ExpenseRecord {
  const ExpenseRecord({
    required this.id,
    required this.amountPaise,
    required this.categoryId,
    required this.categoryName,
    required this.spentAt,
    required this.paymentMethod,
    this.description = '',
    this.label = 'personal',
    this.createdAt,
  });

  final String id;
  final int amountPaise;
  final String categoryId;
  final String categoryName;
  final DateTime spentAt;
  final PaymentMethod paymentMethod;
  final String description;
  final String label;
  final DateTime? createdAt;
}
