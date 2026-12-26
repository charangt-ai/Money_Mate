import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/finance_enums.dart';
import '../../../../core/services/firebase_service.dart';
import '../../../authentication/domain/entities/app_user.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../data/repositories/firestore_payments_repository.dart';
import '../../domain/entities/customer_payment.dart';
import '../../domain/repositories/payments_repository.dart';

class _EmptyPaymentsRepository implements PaymentsRepository {
  @override
  Stream<List<CustomerPayment>> watchCustomerPayments(String customerId) =>
      Stream<List<CustomerPayment>>.value(const <CustomerPayment>[]);

  @override
  Stream<List<PaymentAllocation>> watchOrderAllocations(String orderId) =>
      Stream<List<PaymentAllocation>>.value(const <PaymentAllocation>[]);

  @override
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
  }) {
    throw UnimplementedError('Sign in to collect payments.');
  }
}

final Provider<PaymentsRepository> paymentsRepositoryProvider =
    Provider<PaymentsRepository>((Ref ref) {
      final AppUser? user = ref.watch(authStateProvider).value;
      if (!FirebaseService.isInitialized || user == null) {
        return _EmptyPaymentsRepository();
      }
      return FirestorePaymentsRepository(
        firestore: FirebaseFirestore.instance,
        userId: user.uid,
      );
    });

final customerPaymentsStreamProvider =
    StreamProvider.family<List<CustomerPayment>, String>((
      Ref ref,
      String customerId,
    ) {
      return ref
          .watch(paymentsRepositoryProvider)
          .watchCustomerPayments(customerId);
    });

final orderAllocationsStreamProvider =
    StreamProvider.family<List<PaymentAllocation>, String>((
      Ref ref,
      String orderId,
    ) {
      return ref
          .watch(paymentsRepositoryProvider)
          .watchOrderAllocations(orderId);
    });
