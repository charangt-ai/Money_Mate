import '../../../../core/constants/finance_enums.dart';
import '../entities/customer_payment.dart';

abstract class PaymentsRepository {
  Stream<List<CustomerPayment>> watchCustomerPayments(String customerId);

  Stream<List<PaymentAllocation>> watchOrderAllocations(String orderId);

  Future<String> collectCustomerPayment({
    required String customerId,
    required String customerName,
    required int amountPaise,
    required DateTime receivedAt,
    required PaymentMethod paymentMethod,
    String referenceNumber = '',
    String note = '',
    Map<String, int>? manualAllocationsByOrderId,
    String? idempotencyKey,
  });
}
