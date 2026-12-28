import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/finance_enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/finance_rules.dart';
import '../../domain/entities/borrowing_record.dart';
import '../../domain/repositories/borrowing_repository.dart';
import '../models/borrowing_model.dart';

class FirestoreBorrowingRepository implements BorrowingRepository {
  FirestoreBorrowingRepository({
    required FirebaseFirestore firestore,
    required String userId,
  }) : _firestore = firestore,
       _userId = userId;

  final FirebaseFirestore _firestore;
  final String _userId;

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      _firestore.collection(AppConstants.usersCollection).doc(_userId);

  CollectionReference<Map<String, dynamic>> get _borrowingRef =>
      _userDoc.collection(AppConstants.borrowingCollection);

  CollectionReference<Map<String, dynamic>> get _lendingRef =>
      _userDoc.collection(AppConstants.lendingCollection);

  CollectionReference<Map<String, dynamic>> get _transactionsRef =>
      _userDoc.collection(AppConstants.transactionsCollection);

  @override
  Stream<List<BorrowingRecord>> watchBorrowings() {
    return _borrowingRef
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(BorrowingRecordModel.fromFirestore)
              .toList(growable: false),
        );
  }

  @override
  Stream<BorrowingRecord?> watchBorrowing(String borrowingId) {
    return _borrowingRef.doc(borrowingId).snapshots().map((
      DocumentSnapshot<Map<String, dynamic>> doc,
    ) {
      if (!doc.exists) return null;
      return BorrowingRecordModel.fromFirestore(doc);
    });
  }

  @override
  Stream<List<BorrowingRepayment>> watchRepayments(String borrowingId) {
    return _borrowingRef
        .doc(borrowingId)
        .collection(AppConstants.repaymentsSubcollection)
        .orderBy('paidAt', descending: true)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                    BorrowingRepaymentModel.fromFirestore(doc, borrowingId),
              )
              .toList(growable: false),
        );
  }

  @override
  Future<String> createBorrowing({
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
      label: 'Borrowed amount',
    );
    if (contactId.trim().isEmpty) {
      throw const ValidationException('Please select a lender.');
    }

    final DocumentReference<Map<String, dynamic>> borrowingDoc =
        idempotencyKey != null
        ? _borrowingRef.doc(idempotencyKey)
        : _borrowingRef.doc();
    final DocumentReference<Map<String, dynamic>> txDoc = _transactionsRef.doc(
      'borrow_${borrowingDoc.id}',
    );

    await _firestore.runTransaction((Transaction tx) async {
      final DocumentSnapshot<Map<String, dynamic>> existing = await tx.get(
        borrowingDoc,
      );
      if (existing.exists) return;

      tx.set(borrowingDoc, <String, dynamic>{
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
        'type': 'borrowing_taken',
        'amountPaise': principalAmountPaise,
        'occurredAt': Timestamp.fromDate(date),
        'contactId': contactId,
        'contactName': contactName.trim(),
        'referenceType': 'borrowing',
        'referenceId': borrowingDoc.id,
        'paymentMethod': paymentMethod.value,
        'description': note.trim().isNotEmpty
            ? note.trim()
            : 'Borrowed from $contactName',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    return borrowingDoc.id;
  }

  @override
  Future<RepaymentSplit> recordRepayment({
    required String borrowingId,
    required int amountPaise,
    required DateTime paidAt,
    required PaymentMethod paymentMethod,
    String note = '',
    String? idempotencyKey,
  }) async {
    final DocumentReference<Map<String, dynamic>> borrowingDoc = _borrowingRef
        .doc(borrowingId);
    final CollectionReference<Map<String, dynamic>> repaymentsRef = borrowingDoc
        .collection(AppConstants.repaymentsSubcollection);
    final DocumentReference<Map<String, dynamic>> repaymentDoc =
        idempotencyKey != null
        ? repaymentsRef.doc(idempotencyKey)
        : repaymentsRef.doc();
    final DocumentReference<Map<String, dynamic>> txDoc = _transactionsRef.doc(
      'borrow_rep_${repaymentDoc.id}',
    );
    final DocumentReference<Map<String, dynamic>> excessLendDoc = _lendingRef
        .doc('overpay_${repaymentDoc.id}');
    final DocumentReference<Map<String, dynamic>> excessTxDoc = _transactionsRef
        .doc('lend_${excessLendDoc.id}');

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

      final DocumentSnapshot<Map<String, dynamic>> borrowingSnap = await tx.get(
        borrowingDoc,
      );
      if (!borrowingSnap.exists) {
        throw const AppException('Borrowing record not found.');
      }

      final Map<String, dynamic> data =
          borrowingSnap.data() ?? <String, dynamic>{};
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

      tx.update(borrowingDoc, <String, dynamic>{
        'repaidAmountPaise': newRepaid,
        'status': newStatus.value,
      });

      tx.set(txDoc, <String, dynamic>{
        'type': 'borrowing_repayment',
        'amountPaise': split.appliedPaise,
        'occurredAt': Timestamp.fromDate(paidAt),
        'contactId': contactId,
        'contactName': contactName,
        'referenceType': 'borrowing',
        'referenceId': borrowingId,
        'paymentMethod': paymentMethod.value,
        'description': trimmedNote.isNotEmpty
            ? trimmedNote
            : 'Repayment paid to $contactName',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (split.hasExcess) {
        final String excessNote = trimmedNote.isNotEmpty
            ? trimmedNote
            : 'Excess paid on borrowing repayment (receivable from $contactName)';

        tx.set(excessLendDoc, <String, dynamic>{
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
          'type': 'lending_given',
          'amountPaise': split.excessPaise,
          'occurredAt': Timestamp.fromDate(paidAt),
          'contactId': contactId,
          'contactName': contactName,
          'referenceType': 'lending',
          'referenceId': excessLendDoc.id,
          'paymentMethod': paymentMethod.value,
          'description': excessNote,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });

    return splitResult;
  }
}
