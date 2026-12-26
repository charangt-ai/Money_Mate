import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/finance_enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/finance_rules.dart';
import '../../domain/entities/income_record.dart';
import '../../domain/repositories/income_repository.dart';

class FirestoreIncomeRepository implements IncomeRepository {
  FirestoreIncomeRepository({
    required FirebaseFirestore firestore,
    required String userId,
  }) : _firestore = firestore,
       _userId = userId;

  final FirebaseFirestore _firestore;
  final String _userId;

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      _firestore.collection(AppConstants.usersCollection).doc(_userId);

  CollectionReference<Map<String, dynamic>> get _incomesRef =>
      _userDoc.collection(AppConstants.incomesCollection);

  CollectionReference<Map<String, dynamic>> get _transactionsRef =>
      _userDoc.collection(AppConstants.transactionsCollection);

  @override
  Stream<List<IncomeRecord>> watchIncomes() {
    return _incomesRef
        .orderBy('receivedAt', descending: true)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
                final Map<String, dynamic> data = doc.data();
                return IncomeRecord(
                  id: doc.id,
                  amountPaise: (data['amountPaise'] as num?)?.toInt() ?? 0,
                  source: (data['source'] as String?) ?? 'Other',
                  receivedAt:
                      (data['receivedAt'] as Timestamp?)?.toDate() ??
                      DateTime.now(),
                  paymentMethod: PaymentMethod.fromValue(
                    data['paymentMethod'] as String?,
                  ),
                  description: (data['description'] as String?) ?? '',
                  createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
                );
              })
              .toList(growable: false),
        );
  }

  @override
  Future<String> createIncome({
    required int amountPaise,
    required String source,
    required DateTime receivedAt,
    required PaymentMethod paymentMethod,
    String description = '',
    String? idempotencyKey,
  }) async {
    FinanceRules.validatePositiveAmount(amountPaise, label: 'Income amount');
    final String trimmedSource = source.trim();
    if (trimmedSource.isEmpty) {
      throw const ValidationException('Income source is required.');
    }

    final DocumentReference<Map<String, dynamic>> incomeDoc =
        idempotencyKey != null
        ? _incomesRef.doc(idempotencyKey)
        : _incomesRef.doc();
    final DocumentReference<Map<String, dynamic>> txDoc = _transactionsRef.doc(
      'inc_${incomeDoc.id}',
    );

    await _firestore.runTransaction((Transaction tx) async {
      final DocumentSnapshot<Map<String, dynamic>> existing = await tx.get(
        incomeDoc,
      );
      if (existing.exists) return;

      tx.set(incomeDoc, <String, dynamic>{
        'amountPaise': amountPaise,
        'source': trimmedSource,
        'receivedAt': Timestamp.fromDate(receivedAt),
        'paymentMethod': paymentMethod.value,
        'description': description.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      tx.set(txDoc, <String, dynamic>{
        'type': 'other_income',
        'amountPaise': amountPaise,
        'occurredAt': Timestamp.fromDate(receivedAt),
        'contactId': '',
        'contactName': trimmedSource,
        'referenceType': 'income',
        'referenceId': incomeDoc.id,
        'paymentMethod': paymentMethod.value,
        'description': description.trim().isNotEmpty
            ? description.trim()
            : '$trimmedSource income',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    return incomeDoc.id;
  }
}
