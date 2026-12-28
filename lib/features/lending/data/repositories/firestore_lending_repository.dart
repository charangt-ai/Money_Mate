import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/finance_enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/finance_rules.dart';
import '../../domain/entities/lending_record.dart';
import '../../domain/repositories/lending_repository.dart';
import '../models/lending_model.dart';

class FirestoreLendingRepository implements LendingRepository {
  FirestoreLendingRepository({
    required FirebaseFirestore firestore,
    required String userId,
  }) : _firestore = firestore,
       _userId = userId;

  final FirebaseFirestore _firestore;
  final String _userId;

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      _firestore.collection(AppConstants.usersCollection).doc(_userId);

  CollectionReference<Map<String, dynamic>> get _lendingRef =>
      _userDoc.collection(AppConstants.lendingCollection);

  CollectionReference<Map<String, dynamic>> get _borrowingRef =>
      _userDoc.collection(AppConstants.borrowingCollection);

  CollectionReference<Map<String, dynamic>> get _transactionsRef =>
      _userDoc.collection(AppConstants.transactionsCollection);

  @override
  Stream<List<LendingRecord>> watchLendings() {
    return _lendingRef
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(LendingRecordModel.fromFirestore)
              .toList(growable: false),
        );
  }

  @override
  Stream<LendingRecord?> watchLending(String lendingId) {
    return _lendingRef.doc(lendingId).snapshots().map((
      DocumentSnapshot<Map<String, dynamic>> doc,
    ) {
      if (!doc.exists) return null;
      return LendingRecordModel.fromFirestore(doc);
    });
  }

  @override
  Stream<List<LendingRepayment>> watchRepayments(String lendingId) {
    return _lendingRef
        .doc(lendingId)
        .collection(AppConstants.repaymentsSubcollection)
        .orderBy('paidAt', descending: true)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                    LendingRepaymentModel.fromFirestore(doc, lendingId),
              )
              .toList(growable: false),
        );
  }

  @override
  Future<String> createLending({
    required String contactId,
    required String contactName,
    required int principalAmountPaise,
    required DateTime date,
    required PaymentMethod paymentMethod,
    DateTime? expectedRepaymentDate,
    String note = '',
    String? idempotencyKey,
  }) async {
    FinanceRules.validatePositiveAmount(
      principalAmountPaise,
      label: 'Lending amount',
    );
    if (contactId.trim().isEmpty) {
      throw const ValidationException('Please select a contact.');
    }

    final DocumentReference<Map<String, dynamic>> lendingDoc =
        idempotencyKey != null
        ? _lendingRef.doc(idempotencyKey)
        : _lendingRef.doc();
    final DocumentReference<Map<String, dynamic>> txDoc = _transactionsRef.doc(
      'lend_${lendingDoc.id}',
    );

    await _firestore.runTransaction((Transaction tx) async {
      final DocumentSnapshot<Map<String, dynamic>> existing = await tx.get(
        lendingDoc,
      );
      if (existing.exists) return;

      tx.set(lendingDoc, <String, dynamic>{
        'contactId': contactId,
        'contactName': contactName.trim(),
        'principalAmountPaise': principalAmountPaise,
        'repaidAmountPaise': 0,
        'date': Timestamp.fromDate(date),
        'paymentMethod': paymentMethod.value,
        if (expectedRepaymentDate != null)
          'expectedRepaymentDate': Timestamp.fromDate(expectedRepaymentDate),
        'note': note.trim(),
        'status': RecordStatus.unpaid.value,
        'createdAt': FieldValue.serverTimestamp(),
      });

      tx.set(txDoc, <String, dynamic>{
        'type': 'lending_given',
        'amountPaise': principalAmountPaise,
        'occurredAt': Timestamp.fromDate(date),
        'contactId': contactId,
        'contactName': contactName.trim(),
        'referenceType': 'lending',
        'referenceId': lendingDoc.id,
        'paymentMethod': paymentMethod.value,
        'description': note.trim().isNotEmpty
            ? note.trim()
            : 'Money given to $contactName',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    return lendingDoc.id;
  }

  @override
  Future<RepaymentSplit> recordRepayment({
    required String lendingId,
    required int amountPaise,
    required DateTime paidAt,
    required PaymentMethod paymentMethod,
    String note = '',
    String? idempotencyKey,
  }) async {
    final DocumentReference<Map<String, dynamic>> lendingDoc = _lendingRef.doc(
      lendingId,
    );
    final CollectionReference<Map<String, dynamic>> repaymentsRef = lendingDoc
        .collection(AppConstants.repaymentsSubcollection);
    final DocumentReference<Map<String, dynamic>> repaymentDoc =
        idempotencyKey != null
        ? repaymentsRef.doc(idempotencyKey)
        : repaymentsRef.doc();
    final DocumentReference<Map<String, dynamic>> txDoc = _transactionsRef.doc(
      'lend_rep_${repaymentDoc.id}',
    );
    final DocumentReference<Map<String, dynamic>> excessBorrowDoc = _borrowingRef
        .doc('overpay_${repaymentDoc.id}');
    final DocumentReference<Map<String, dynamic>> excessTxDoc = _transactionsRef
        .doc('borrow_${excessBorrowDoc.id}');

    late RepaymentSplit splitResult;

    await _firestore.runTransaction((Transaction tx) async {
      final DocumentSnapshot<Map<String, dynamic>> existingRepayment = await tx
          .get(repaymentDoc);
      if (existingRepayment.exists) {
        final int prevAmount =
            (existingRepayment.data()?['amountPaise'] as num?)?.toInt() ??
            amountPaise;
        splitResult = RepaymentSplit(appliedPaise: prevAmount, excessPaise: 0);
        return;
      }

      final DocumentSnapshot<Map<String, dynamic>> lendingSnap = await tx.get(
        lendingDoc,
      );
      if (!lendingSnap.exists) {
        throw const AppException('Lending record not found.');
      }

      final Map<String, dynamic> data =
          lendingSnap.data() ?? <String, dynamic>{};
      final int principal =
          (data['principalAmountPaise'] as num?)?.toInt() ?? 0;
      final int currentRepaid =
          (data['repaidAmountPaise'] as num?)?.toInt() ?? 0;
      final int outstanding = FinanceRules.calculateOutstandingPaise(
        principalPaise: principal,
        repaidPaise: currentRepaid,
      );

      final RepaymentSplit split = FinanceRules.splitRepaymentWithExcess(
        repaymentPaise: amountPaise,
        outstandingPaise: outstanding,
      );
      splitResult = split;

      final int newRepaid = currentRepaid + split.appliedPaise;
      final RecordStatus newStatus = FinanceRules.deriveStatus(
        principalPaise: principal,
        repaidPaise: newRepaid,
      );
      final String contactId = (data['contactId'] as String?) ?? '';
      final String contactName = (data['contactName'] as String?) ?? '';
      final String trimmedNote = note.trim();

      tx.set(repaymentDoc, <String, dynamic>{
        'amountPaise': split.appliedPaise,
        'paidAt': Timestamp.fromDate(paidAt),
        'paymentMethod': paymentMethod.value,
        'note': trimmedNote,
        'transactionId': txDoc.id,
        'createdAt': FieldValue.serverTimestamp(),
      });

      tx.update(lendingDoc, <String, dynamic>{
        'repaidAmountPaise': newRepaid,
        'status': newStatus.value,
      });

      tx.set(txDoc, <String, dynamic>{
        'type': 'lending_repayment',
        'amountPaise': split.appliedPaise,
        'occurredAt': Timestamp.fromDate(paidAt),
        'contactId': contactId,
        'contactName': contactName,
        'referenceType': 'lending',
        'referenceId': lendingId,
        'paymentMethod': paymentMethod.value,
        'description': trimmedNote.isNotEmpty
            ? trimmedNote
            : 'Repayment received from $contactName',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (split.hasExcess) {
        final String excessNote = trimmedNote.isNotEmpty
            ? trimmedNote
            : 'Excess received on lending repayment (payable to $contactName)';

        tx.set(excessBorrowDoc, <String, dynamic>{
          'contactId': contactId,
          'contactName': contactName,
          'principalAmountPaise': split.excessPaise,
          'repaidAmountPaise': 0,
          'date': Timestamp.fromDate(paidAt),
          'paymentMethod': paymentMethod.value,
          'note': excessNote,
          'status': RecordStatus.unpaid.value,
          'createdAt': FieldValue.serverTimestamp(),
        });

        tx.set(excessTxDoc, <String, dynamic>{
          'type': 'borrowing_taken',
          'amountPaise': split.excessPaise,
          'occurredAt': Timestamp.fromDate(paidAt),
          'contactId': contactId,
          'contactName': contactName,
          'referenceType': 'borrowing',
          'referenceId': excessBorrowDoc.id,
          'paymentMethod': paymentMethod.value,
          'description': excessNote,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });

    return splitResult;
  }
}
