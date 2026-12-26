import '../../../../core/constants/finance_enums.dart';
import '../../../../core/utils/finance_rules.dart';

/// Snapshot of a line item stored inside an order.
class OrderItem {
  const OrderItem({
    required this.id,
    required this.description,
    required this.quantity,
    required this.unitPricePaise,
    required this.lineTotalPaise,
  });

  final String id;
  final String description;
  final int quantity;
  final int unitPricePaise;
  final int lineTotalPaise;
}

/// Customer sales order with cached allocated payment total.
class CustomerOrder {
  const CustomerOrder({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.orderNumber,
    required this.orderDate,
    required this.subtotalPaise,
    required this.discountPaise,
    required this.taxPaise,
    required this.totalPaise,
    required this.paidPaise,
    this.note = '',
    this.status = RecordStatus.unpaid,
    this.createdAt,
  });

  final String id;
  final String customerId;
  final String customerName;
  final String orderNumber;
  final DateTime orderDate;
  final int subtotalPaise;
  final int discountPaise;
  final int taxPaise;
  final int totalPaise;
  final int paidPaise;
  final String note;
  final RecordStatus status;
  final DateTime? createdAt;

  int get outstandingPaise => FinanceRules.calculateOutstandingPaise(
    principalPaise: totalPaise,
    repaidPaise: paidPaise,
  );

  bool get isSettled => outstandingPaise == 0;
}
