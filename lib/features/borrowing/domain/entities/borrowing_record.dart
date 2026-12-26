import '../../../../core/constants/finance_enums.dart';
import '../../../../core/utils/finance_rules.dart';

/// A single money-borrowed record.
class BorrowingRecord {
  const BorrowingRecord({
    required this.id,
    required this.contactId,
    required this.contactName,
    required this.principalAmountPaise,
    required this.repaidAmountPaise,
    required this.date,
    required this.paymentMethod,
    this.expectedRepaymentDate,
    this.note = '',
    this.status = RecordStatus.unpaid,
    this.createdAt,
  });

  final String id;
  final String contactId;
  final String contactName;
  final int principalAmountPaise;
  final int repaidAmountPaise;
  final DateTime date;
  final PaymentMethod paymentMethod;
  final DateTime? expectedRepaymentDate;
  final String note;
  final RecordStatus status;
  final DateTime? createdAt;

  int get remainingPaise => FinanceRules.calculateOutstandingPaise(
    principalPaise: principalAmountPaise,
    repaidPaise: repaidAmountPaise,
  );

  bool get isSettled => remainingPaise == 0;
}

/// A single repayment made against a [BorrowingRecord].
class BorrowingRepayment {
  const BorrowingRepayment({
    required this.id,
    required this.borrowingId,
    required this.amountPaise,
    required this.paidAt,
    required this.paymentMethod,
    this.note = '',
    this.transactionId = '',
  });

  final String id;
  final String borrowingId;
  final int amountPaise;
  final DateTime paidAt;
  final PaymentMethod paymentMethod;
  final String note;
  final String transactionId;
}
