import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/finance_enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/finance_rules.dart';
import '../../domain/entities/customer_order.dart';
import '../../domain/repositories/orders_repository.dart';
import '../models/order_model.dart';

class FirestoreOrdersRepository implements OrdersRepository {
  FirestoreOrdersRepository({
    required FirebaseFirestore firestore,
    required String userId,
  }) : _firestore = firestore,
       _userId = userId;

  final FirebaseFirestore _firestore;
  final String _userId;

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      _firestore.collection(AppConstants.usersCollection).doc(_userId);

  CollectionReference<Map<String, dynamic>> get _ordersRef =>
      _userDoc.collection(AppConstants.ordersCollection);

  CollectionReference<Map<String, dynamic>> get _paymentsRef =>
      _userDoc.collection(AppConstants.customerPaymentsCollection);

  CollectionReference<Map<String, dynamic>> get _allocationsRef =>
      _userDoc.collection(AppConstants.paymentAllocationsCollection);

  CollectionReference<Map<String, dynamic>> get _transactionsRef =>
      _userDoc.collection(AppConstants.transactionsCollection);

  @override
  Stream<List<CustomerOrder>> watchAllOrders() {
    return _ordersRef
        .orderBy('orderDate', descending: true)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(CustomerOrderModel.fromFirestore)
              .toList(growable: false),
        );
  }

  @override
  Stream<List<CustomerOrder>> watchCustomerOrders(String customerId) {
    return _ordersRef
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
          final List<CustomerOrder> orders = snapshot.docs
              .map(CustomerOrderModel.fromFirestore)
              .toList();
          orders.sort(
            (CustomerOrder a, CustomerOrder b) =>
                b.orderDate.compareTo(a.orderDate),
          );
          return orders;
        });
  }

  @override
  Stream<CustomerOrder?> watchOrder(String orderId) {
    return _ordersRef.doc(orderId).snapshots().map((
      DocumentSnapshot<Map<String, dynamic>> doc,
    ) {
      if (!doc.exists) return null;
      return CustomerOrderModel.fromFirestore(doc);
    });
  }

  @override
  Stream<List<OrderItem>> watchOrderItems(String orderId) {
    return _ordersRef
        .doc(orderId)
        .collection(AppConstants.orderItemsSubcollection)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map(OrderItemModel.fromFirestore)
              .toList(growable: false),
        );
  }

  @override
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
  }) async {
    if (customerId.trim().isEmpty) {
      throw const ValidationException('Customer is required.');
    }
    if (discountPaise < 0 || taxPaise < 0) {
      throw const ValidationException('Discount and tax cannot be negative.');
    }

    final int totalPaise = subtotalPaise - discountPaise + taxPaise;
    FinanceRules.validatePositiveAmount(totalPaise, label: 'Order total');

    if (immediatePaymentPaise < 0 || immediatePaymentPaise > totalPaise) {
      throw const ValidationException(
        'Immediate payment must be between ₹0 and the order total.',
      );
    }

    final DocumentReference<Map<String, dynamic>> orderDoc =
        idempotencyKey != null
        ? _ordersRef.doc(idempotencyKey)
        : _ordersRef.doc();
    final String orderNumber = _generateOrderNumber(orderDate, orderDoc.id);
    final RecordStatus status = FinanceRules.deriveStatus(
      principalPaise: totalPaise,
      repaidPaise: immediatePaymentPaise,
    );

    final DocumentReference<Map<String, dynamic>> orderTxDoc = _transactionsRef
        .doc('ord_${orderDoc.id}');

    await _firestore.runTransaction((Transaction tx) async {
      final DocumentSnapshot<Map<String, dynamic>> existing = await tx.get(
        orderDoc,
      );
      if (existing.exists) return;

      tx.set(orderDoc, <String, dynamic>{
        'customerId': customerId,
        'customerName': customerName.trim(),
        'orderNumber': orderNumber,
        'orderDate': Timestamp.fromDate(orderDate),
        'subtotalPaise': subtotalPaise,
        'discountPaise': discountPaise,
        'taxPaise': taxPaise,
        'totalPaise': totalPaise,
        'paidPaise': immediatePaymentPaise,
        'note': note.trim(),
        'status': status.value,
        'createdAt': FieldValue.serverTimestamp(),
      });

      for (int i = 0; i < items.length; i++) {
        final NewOrderItemInput item = items[i];
        final DocumentReference<Map<String, dynamic>> itemDoc = orderDoc
            .collection(AppConstants.orderItemsSubcollection)
            .doc('item_$i');
        tx.set(itemDoc, <String, dynamic>{
          'description': item.description.trim(),
          'quantity': item.quantity,
          'unitPricePaise': item.unitPricePaise,
          'lineTotalPaise': item.lineTotalPaise,
        });
      }

      tx.set(orderTxDoc, <String, dynamic>{
        'type': 'customer_order',
        'amountPaise': totalPaise,
        'occurredAt': Timestamp.fromDate(orderDate),
        'contactId': customerId,
        'contactName': customerName.trim(),
        'referenceType': 'order',
        'referenceId': orderDoc.id,
        'paymentMethod': paymentMethod.value,
        'description': note.trim().isNotEmpty
            ? '$orderNumber • ${note.trim()}'
            : 'Order $orderNumber for $customerName',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (immediatePaymentPaise > 0) {
        final DocumentReference<Map<String, dynamic>> paymentDoc = _paymentsRef
            .doc('pay_${orderDoc.id}');
        final DocumentReference<Map<String, dynamic>> allocDoc = _allocationsRef
            .doc('alloc_${orderDoc.id}');
        final DocumentReference<Map<String, dynamic>> payTxDoc =
            _transactionsRef.doc('cpay_${paymentDoc.id}');

        tx.set(paymentDoc, <String, dynamic>{
          'customerId': customerId,
          'customerName': customerName.trim(),
          'amountPaise': immediatePaymentPaise,
          'receivedAt': Timestamp.fromDate(orderDate),
          'paymentMethod': paymentMethod.value,
          'referenceNumber': '',
          'note': 'Payment at order $orderNumber',
          'createdAt': FieldValue.serverTimestamp(),
        });

        tx.set(allocDoc, <String, dynamic>{
          'paymentId': paymentDoc.id,
          'orderId': orderDoc.id,
          'customerId': customerId,
          'amountPaise': immediatePaymentPaise,
          'createdAt': FieldValue.serverTimestamp(),
        });

        tx.set(payTxDoc, <String, dynamic>{
          'type': 'customer_payment',
          'amountPaise': immediatePaymentPaise,
          'occurredAt': Timestamp.fromDate(orderDate),
          'contactId': customerId,
          'contactName': customerName.trim(),
          'referenceType': 'customer',
          'referenceId': customerId,
          'paymentMethod': paymentMethod.value,
          'description': 'Payment for $orderNumber from $customerName',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });

    return orderDoc.id;
  }

  String _generateOrderNumber(DateTime date, String docId) {
    final String y = date.year.toString();
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    final String suffix = docId.length >= 4
        ? docId.substring(0, 4).toUpperCase()
        : docId;
    return 'ORD-$y$m$d-$suffix';
  }
}
