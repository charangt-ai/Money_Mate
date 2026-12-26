import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/finance_enums.dart';
import '../../../../core/utils/finance_rules.dart';
import '../../domain/entities/borrowing_record.dart';

class BorrowingRecordModel extends BorrowingRecord {
  const BorrowingRecordModel({
    required super.id,
    required super.contactId,
    required super.contactName,
    required super.principalAmountPaise,
    required super.repaidAmountPaise,
    required super.date,
    required super.paymentMethod,
    super.expectedRepaymentDate,
    super.note,
    super.status,
    super.createdAt,
  });

  factory BorrowingRecordModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    final int principal = (data['principalAmountPaise'] as num?)?.toInt() ?? 0;
    final int repaid = (data['repaidAmountPaise'] as num?)?.toInt() ?? 0;
    return BorrowingRecordModel(
      id: doc.id,
      contactId: (data['contactId'] as String?) ?? '',
      contactName: (data['contactName'] as String?) ?? '',
      principalAmountPaise: principal,
      repaidAmountPaise: repaid,
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      paymentMethod: PaymentMethod.fromValue(data['paymentMethod'] as String?),
      expectedRepaymentDate: (data['expectedRepaymentDate'] as Timestamp?)
          ?.toDate(),
      note: (data['note'] as String?) ?? '',
      status: FinanceRules.deriveStatus(
        principalPaise: principal,
        repaidPaise: repaid,
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

class BorrowingRepaymentModel extends BorrowingRepayment {
  const BorrowingRepaymentModel({
    required super.id,
    required super.borrowingId,
    required super.amountPaise,
    required super.paidAt,
    required super.paymentMethod,
    super.note,
    super.transactionId,
  });

  factory BorrowingRepaymentModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String borrowingId,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return BorrowingRepaymentModel(
      id: doc.id,
      borrowingId: borrowingId,
      amountPaise: (data['amountPaise'] as num?)?.toInt() ?? 0,
      paidAt: (data['paidAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      paymentMethod: PaymentMethod.fromValue(data['paymentMethod'] as String?),
      note: (data['note'] as String?) ?? '',
      transactionId: (data['transactionId'] as String?) ?? '',
    );
  }
}
