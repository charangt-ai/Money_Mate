import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/finance_enums.dart';
import '../../../../core/services/firebase_service.dart';
import '../../../authentication/domain/entities/app_user.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../data/repositories/firestore_expenses_repository.dart';
import '../../domain/entities/expense_record.dart';
import '../../domain/repositories/expenses_repository.dart';

class _EmptyExpensesRepository implements ExpensesRepository {
  @override
  Stream<List<ExpenseRecord>> watchExpenses() =>
      Stream<List<ExpenseRecord>>.value(const <ExpenseRecord>[]);

  @override
  Stream<List<ExpenseCategory>> watchCategories() =>
      Stream<List<ExpenseCategory>>.value(ExpenseCategory.defaults);

  @override
  Future<String> createExpense({
    required int amountPaise,
    required String categoryId,
    required String categoryName,
    required DateTime spentAt,
    required PaymentMethod paymentMethod,
    String description = '',
    String label = 'personal',
    String? idempotencyKey,
  }) {
    throw UnimplementedError('Sign in to record expenses.');
  }

  @override
  Future<void> saveCategory({
    String? categoryId,
    required String name,
    bool isActive = true,
  }) async {}
}

final Provider<ExpensesRepository> expensesRepositoryProvider =
    Provider<ExpensesRepository>((Ref ref) {
      final AppUser? user = ref.watch(authStateProvider).value;
      if (!FirebaseService.isInitialized || user == null) {
        return _EmptyExpensesRepository();
      }
      return FirestoreExpensesRepository(
        firestore: FirebaseFirestore.instance,
        userId: user.uid,
      );
    });

final StreamProvider<List<ExpenseRecord>> expensesStreamProvider =
    StreamProvider<List<ExpenseRecord>>((Ref ref) {
      return ref.watch(expensesRepositoryProvider).watchExpenses();
    });

final StreamProvider<List<ExpenseCategory>> expenseCategoriesProvider =
    StreamProvider<List<ExpenseCategory>>((Ref ref) {
      return ref.watch(expensesRepositoryProvider).watchCategories();
    });
