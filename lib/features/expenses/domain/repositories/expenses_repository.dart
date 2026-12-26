import '../../../../core/constants/finance_enums.dart';
import '../entities/expense_record.dart';

abstract class ExpensesRepository {
  Stream<List<ExpenseRecord>> watchExpenses();

  Stream<List<ExpenseCategory>> watchCategories();

  Future<String> createExpense({
    required int amountPaise,
    required String categoryId,
    required String categoryName,
    required DateTime spentAt,
    required PaymentMethod paymentMethod,
    String description = '',
    String label = 'personal',
    String? idempotencyKey,
  });

  Future<void> saveCategory({
    String? categoryId,
    required String name,
    bool isActive = true,
  });
}
