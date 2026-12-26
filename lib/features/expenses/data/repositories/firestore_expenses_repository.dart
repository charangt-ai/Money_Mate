import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/finance_enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/finance_rules.dart';
import '../../domain/entities/expense_record.dart';
import '../../domain/repositories/expenses_repository.dart';

class FirestoreExpensesRepository implements ExpensesRepository {
  FirestoreExpensesRepository({
    required FirebaseFirestore firestore,
    required String userId,
  }) : _firestore = firestore,
       _userId = userId;

  final FirebaseFirestore _firestore;
  final String _userId;

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      _firestore.collection(AppConstants.usersCollection).doc(_userId);

  CollectionReference<Map<String, dynamic>> get _expensesRef =>
      _userDoc.collection(AppConstants.expensesCollection);

  CollectionReference<Map<String, dynamic>> get _categoriesRef =>
      _userDoc.collection(AppConstants.categoriesCollection);

  CollectionReference<Map<String, dynamic>> get _transactionsRef =>
      _userDoc.collection(AppConstants.transactionsCollection);

  @override
  Stream<List<ExpenseRecord>> watchExpenses() {
    return _expensesRef
        .orderBy('spentAt', descending: true)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
                final Map<String, dynamic> data = doc.data();
                return ExpenseRecord(
                  id: doc.id,
                  amountPaise: (data['amountPaise'] as num?)?.toInt() ?? 0,
                  categoryId: (data['categoryId'] as String?) ?? 'other',
                  categoryName: (data['categoryName'] as String?) ?? 'Other',
                  spentAt:
                      (data['spentAt'] as Timestamp?)?.toDate() ??
                      DateTime.now(),
                  paymentMethod: PaymentMethod.fromValue(
                    data['paymentMethod'] as String?,
                  ),
                  description: (data['description'] as String?) ?? '',
                  label: (data['label'] as String?) ?? 'personal',
                  createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
                );
              })
              .toList(growable: false),
        );
  }

  @override
  Stream<List<ExpenseCategory>> watchCategories() {
    return _categoriesRef.snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      if (snapshot.docs.isEmpty) {
        return ExpenseCategory.defaults;
      }
      final Map<String, ExpenseCategory> byId = <String, ExpenseCategory>{
        for (final ExpenseCategory c in ExpenseCategory.defaults) c.id: c,
      };
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snapshot.docs) {
        final Map<String, dynamic> data = doc.data();
        if ((data['type'] as String?) == 'expense' || data['type'] == null) {
          byId[doc.id] = ExpenseCategory(
            id: doc.id,
            name: (data['name'] as String?) ?? doc.id,
            isActive: (data['isActive'] as bool?) ?? true,
          );
        }
      }
      return byId.values.toList(growable: false);
    });
  }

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
  }) async {
    FinanceRules.validatePositiveAmount(amountPaise, label: 'Expense amount');

    final DocumentReference<Map<String, dynamic>> expenseDoc =
        idempotencyKey != null
        ? _expensesRef.doc(idempotencyKey)
        : _expensesRef.doc();
    final DocumentReference<Map<String, dynamic>> txDoc = _transactionsRef.doc(
      'exp_${expenseDoc.id}',
    );

    await _firestore.runTransaction((Transaction tx) async {
      final DocumentSnapshot<Map<String, dynamic>> existing = await tx.get(
        expenseDoc,
      );
      if (existing.exists) return;

      tx.set(expenseDoc, <String, dynamic>{
        'amountPaise': amountPaise,
        'categoryId': categoryId,
        'categoryName': categoryName,
        'spentAt': Timestamp.fromDate(spentAt),
        'paymentMethod': paymentMethod.value,
        'description': description.trim(),
        'label': label,
        'createdAt': FieldValue.serverTimestamp(),
      });

      tx.set(txDoc, <String, dynamic>{
        'type': 'expense',
        'amountPaise': amountPaise,
        'occurredAt': Timestamp.fromDate(spentAt),
        'contactId': '',
        'contactName': categoryName,
        'referenceType': 'expense',
        'referenceId': expenseDoc.id,
        'paymentMethod': paymentMethod.value,
        'description': description.trim().isNotEmpty
            ? description.trim()
            : '$categoryName expense',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    return expenseDoc.id;
  }

  @override
  Future<void> saveCategory({
    String? categoryId,
    required String name,
    bool isActive = true,
  }) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Category name is required.');
    }
    final DocumentReference<Map<String, dynamic>> doc = categoryId != null
        ? _categoriesRef.doc(categoryId)
        : _categoriesRef.doc();
    await doc.set(<String, dynamic>{
      'name': trimmed,
      'type': 'expense',
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
