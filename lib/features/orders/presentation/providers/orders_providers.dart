import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/finance_enums.dart';
import '../../../../core/services/firebase_service.dart';
import '../../../authentication/domain/entities/app_user.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../data/repositories/firestore_orders_repository.dart';
import '../../domain/entities/customer_order.dart';
import '../../domain/repositories/orders_repository.dart';

class _EmptyOrdersRepository implements OrdersRepository {
  @override
  Stream<List<CustomerOrder>> watchAllOrders() =>
      Stream<List<CustomerOrder>>.value(const <CustomerOrder>[]);

  @override
  Stream<List<CustomerOrder>> watchCustomerOrders(String customerId) =>
      Stream<List<CustomerOrder>>.value(const <CustomerOrder>[]);

  @override
  Stream<CustomerOrder?> watchOrder(String orderId) =>
      Stream<CustomerOrder?>.value(null);

  @override
  Stream<List<OrderItem>> watchOrderItems(String orderId) =>
      Stream<List<OrderItem>>.value(const <OrderItem>[]);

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
  }) {
    throw UnimplementedError('Sign in to create orders.');
  }
}

final Provider<OrdersRepository> ordersRepositoryProvider =
    Provider<OrdersRepository>((Ref ref) {
      final AppUser? user = ref.watch(authStateProvider).value;
      if (!FirebaseService.isInitialized || user == null) {
        return _EmptyOrdersRepository();
      }
      return FirestoreOrdersRepository(
        firestore: FirebaseFirestore.instance,
        userId: user.uid,
      );
    });

final StreamProvider<List<CustomerOrder>> allOrdersStreamProvider =
    StreamProvider<List<CustomerOrder>>((Ref ref) {
      return ref.watch(ordersRepositoryProvider).watchAllOrders();
    });

final customerOrdersStreamProvider =
    StreamProvider.family<List<CustomerOrder>, String>((
      Ref ref,
      String customerId,
    ) {
      return ref
          .watch(ordersRepositoryProvider)
          .watchCustomerOrders(customerId);
    });

final orderDetailProvider = StreamProvider.family<CustomerOrder?, String>((
  Ref ref,
  String orderId,
) {
  return ref.watch(ordersRepositoryProvider).watchOrder(orderId);
});

final orderItemsProvider = StreamProvider.family<List<OrderItem>, String>((
  Ref ref,
  String orderId,
) {
  return ref.watch(ordersRepositoryProvider).watchOrderItems(orderId);
});
