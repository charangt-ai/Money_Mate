import '../../../../core/constants/finance_enums.dart';
import '../entities/lending_record.dart';

abstract class LendingRepository {
  Stream<List<LendingRecord>> watchLendings();

  Stream<LendingRecord?> watchLending(String lendingId);

  Stream<List<LendingRepayment>> watchRepayments(String lendingId);

  Future<String> createLending({
    required String contactId,
    required String contactName,
    required int principalAmountPaise,
    required DateTime date,
    required PaymentMethod paymentMethod,
    DateTime? expectedRepaymentDate,
    String note = '',
    String? idempotencyKey,
  });

  Future<void> recordRepayment({
    required String lendingId,
    required int amountPaise,
    required DateTime paidAt,
    required PaymentMethod paymentMethod,
    String note = '',
    String? idempotencyKey,
  });
}
