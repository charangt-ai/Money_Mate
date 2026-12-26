import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/finance_rules.dart';
import '../../domain/entities/customer_order.dart';

class CustomerOrderModel extends CustomerOrder {
  const CustomerOrderModel({
    required super.id,
    required super.customerId,
    required super.customerName,
    required super.orderNumber,
    required super.orderDate,
    required super.subtotalPaise,
    required super.discountPaise,
    required super.taxPaise,
    required super.totalPaise,
    required super.paidPaise,
    super.note,
    super.status,
    super.createdAt,
  });

  factory CustomerOrderModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    final int total = (data['totalPaise'] as num?)?.toInt() ?? 0;
    final int paid = (data['paidPaise'] as num?)?.toInt() ?? 0;
    return CustomerOrderModel(
      id: doc.id,
      customerId: (data['customerId'] as String?) ?? '',
      customerName: (data['customerName'] as String?) ?? '',
      orderNumber: (data['orderNumber'] as String?) ?? '',
      orderDate: (data['orderDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      subtotalPaise: (data['subtotalPaise'] as num?)?.toInt() ?? 0,
      discountPaise: (data['discountPaise'] as num?)?.toInt() ?? 0,
      taxPaise: (data['taxPaise'] as num?)?.toInt() ?? 0,
      totalPaise: total,
      paidPaise: paid,
      note: (data['note'] as String?) ?? '',
      status: FinanceRules.deriveStatus(
        principalPaise: total,
        repaidPaise: paid,
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

class OrderItemModel extends OrderItem {
  const OrderItemModel({
    required super.id,
    required super.description,
    required super.quantity,
    required super.unitPricePaise,
    required super.lineTotalPaise,
  });

  factory OrderItemModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return OrderItemModel(
      id: doc.id,
      description: (data['description'] as String?) ?? '',
      quantity: (data['quantity'] as num?)?.toInt() ?? 0,
      unitPricePaise: (data['unitPricePaise'] as num?)?.toInt() ?? 0,
      lineTotalPaise: (data['lineTotalPaise'] as num?)?.toInt() ?? 0,
    );
  }
}
