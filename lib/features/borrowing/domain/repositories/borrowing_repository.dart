import '../../../../core/constants/finance_enums.dart';
import '../../../../core/utils/finance_rules.dart';
import '../entities/borrowing_record.dart';

abstract class BorrowingRepository {
  Stream<List<BorrowingRecord>> watchBorrowings();

  Stream<BorrowingRecord?> watchBorrowing(String borrowingId);

  Stream<List<BorrowingRepayment>> watchRepayments(String borrowingId);

  Future<String> createBorrowing({
    required String contactId,
    required String contactName,
    required int principalAmountPaise,
    required DateTime date,
    required PaymentMethod paymentMethod,
    DateTime? expectedRepaymentDate,
    String note = '',
    String? idempotencyKey,
  });

  Future<RepaymentSplit> recordRepayment({
    required String borrowingId,
    required int amountPaise,
    required DateTime paidAt,
    required PaymentMethod paymentMethod,
    String note = '',
    String? idempotencyKey,
  });
}
