import '../../../../core/constants/finance_enums.dart';

class CustomerPayment {
  const CustomerPayment({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.amountPaise,
    required this.receivedAt,
    required this.paymentMethod,
    this.referenceNumber = '',
    this.note = '',
    this.createdAt,
  });

  final String id;
  final String customerId;
  final String customerName;
  final int amountPaise;
  final DateTime receivedAt;
  final PaymentMethod paymentMethod;
  final String referenceNumber;
  final String note;
  final DateTime? createdAt;
}

class PaymentAllocation {
  const PaymentAllocation({
    required this.id,
    required this.paymentId,
    required this.orderId,
    required this.customerId,
    required this.amountPaise,
  });

  final String id;
  final String paymentId;
  final String orderId;
  final String customerId;
  final int amountPaise;
}
