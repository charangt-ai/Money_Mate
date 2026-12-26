import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/finance_enums.dart';
import '../../domain/entities/transaction_entry.dart';
import '../../domain/repositories/transactions_repository.dart';

class FirestoreTransactionsRepository implements TransactionsRepository {
  FirestoreTransactionsRepository({
    required FirebaseFirestore firestore,
    required String userId,
  }) : _firestore = firestore,
       _userId = userId;

  final FirebaseFirestore _firestore;
  final String _userId;

  @override
  Stream<List<TransactionEntry>> watchTransactions() {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(_userId)
        .collection(AppConstants.transactionsCollection)
        .orderBy('occurredAt', descending: true)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
                final Map<String, dynamic> data = doc.data();
                return TransactionEntry(
                  id: doc.id,
                  type: (data['type'] as String?) ?? '',
                  amountPaise: (data['amountPaise'] as num?)?.toInt() ?? 0,
                  occurredAt:
                      (data['occurredAt'] as Timestamp?)?.toDate() ??
                      DateTime.now(),
                  paymentMethod: PaymentMethod.fromValue(
                    data['paymentMethod'] as String?,
                  ),
                  contactId: (data['contactId'] as String?) ?? '',
                  contactName: (data['contactName'] as String?) ?? '',
                  referenceType: (data['referenceType'] as String?) ?? '',
                  referenceId: (data['referenceId'] as String?) ?? '',
                  description: (data['description'] as String?) ?? '',
                );
              })
              .toList(growable: false),
        );
  }
}
