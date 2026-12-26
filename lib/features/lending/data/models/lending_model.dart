import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/finance_enums.dart';
import '../../../../core/utils/finance_rules.dart';
import '../../domain/entities/lending_record.dart';

class LendingRecordModel extends LendingRecord {
  const LendingRecordModel({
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

  factory LendingRecordModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    final int principal = (data['principalAmountPaise'] as num?)?.toInt() ?? 0;
    final int repaid = (data['repaidAmountPaise'] as num?)?.toInt() ?? 0;
    return LendingRecordModel(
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

class LendingRepaymentModel extends LendingRepayment {
  const LendingRepaymentModel({
    required super.id,
    required super.lendingId,
    required super.amountPaise,
    required super.paidAt,
    required super.paymentMethod,
    super.note,
    super.transactionId,
  });

  factory LendingRepaymentModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String lendingId,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return LendingRepaymentModel(
      id: doc.id,
      lendingId: lendingId,
      amountPaise: (data['amountPaise'] as num?)?.toInt() ?? 0,
      paidAt: (data['paidAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      paymentMethod: PaymentMethod.fromValue(data['paymentMethod'] as String?),
      note: (data['note'] as String?) ?? '',
      transactionId: (data['transactionId'] as String?) ?? '',
    );
  }
}
