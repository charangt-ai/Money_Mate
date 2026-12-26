import '../../../../core/constants/finance_enums.dart';
import '../entities/customer_order.dart';

class NewOrderItemInput {
  const NewOrderItemInput({
    required this.description,
    required this.quantity,
    required this.unitPricePaise,
  });

  final String description;
  final int quantity;
  final int unitPricePaise;

  int get lineTotalPaise => quantity * unitPricePaise;
}

abstract class OrdersRepository {
  Stream<List<CustomerOrder>> watchAllOrders();

  Stream<List<CustomerOrder>> watchCustomerOrders(String customerId);

  Stream<CustomerOrder?> watchOrder(String orderId);

  Stream<List<OrderItem>> watchOrderItems(String orderId);

  Future<String> createOrder({
    required String customerId,
    required String customerName,
    required DateTime orderDate,
    required List<NewOrderItemInput> items,
    required int subtotalPaise,
    int discountPaise = 0,
    int taxPaise = 0,
    int immediatePaymentPaise = 0,
    PaymentMethod paymentMethod = PaymentMethod.cash,
    String note = '',
    String? idempotencyKey,
  });
}
