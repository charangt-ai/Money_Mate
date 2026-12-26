import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/finance_enums.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/finance_rules.dart';
import '../../domain/entities/customer_payment.dart';
import '../../domain/repositories/payments_repository.dart';

class FirestorePaymentsRepository implements PaymentsRepository {
  FirestorePaymentsRepository({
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
  Stream<List<CustomerPayment>> watchCustomerPayments(String customerId) {
    return _paymentsRef
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
          final List<CustomerPayment> payments = snapshot.docs.map((
            QueryDocumentSnapshot<Map<String, dynamic>> doc,
          ) {
            final Map<String, dynamic> data = doc.data();
            return CustomerPayment(
              id: doc.id,
              customerId: (data['customerId'] as String?) ?? '',
              customerName: (data['customerName'] as String?) ?? '',
              amountPaise: (data['amountPaise'] as num?)?.toInt() ?? 0,
              receivedAt:
                  (data['receivedAt'] as Timestamp?)?.toDate() ??
                  DateTime.now(),
              paymentMethod: PaymentMethod.fromValue(
                data['paymentMethod'] as String?,
              ),
              referenceNumber: (data['referenceNumber'] as String?) ?? '',
              note: (data['note'] as String?) ?? '',
              createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
            );
          }).toList();
          payments.sort(
            (CustomerPayment a, CustomerPayment b) =>
                b.receivedAt.compareTo(a.receivedAt),
          );
          return payments;
        });
  }

  @override
  Stream<List<PaymentAllocation>> watchOrderAllocations(String orderId) {
    return _allocationsRef
        .where('orderId', isEqualTo: orderId)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
                final Map<String, dynamic> data = doc.data();
                return PaymentAllocation(
                  id: doc.id,
                  paymentId: (data['paymentId'] as String?) ?? '',
                  orderId: (data['orderId'] as String?) ?? '',
                  customerId: (data['customerId'] as String?) ?? '',
                  amountPaise: (data['amountPaise'] as num?)?.toInt() ?? 0,
                );
              })
              .toList(growable: false),
        );
  }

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
  }) async {
    FinanceRules.validatePositiveAmount(amountPaise, label: 'Payment amount');

    final QuerySnapshot<Map<String, dynamic>> customerOrdersSnap =
        await _ordersRef.where('customerId', isEqualTo: customerId).get();

    final List<DocumentReference<Map<String, dynamic>>> orderRefs =
        customerOrdersSnap.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> d) => d.reference)
            .toList(growable: false);

    final DocumentReference<Map<String, dynamic>> paymentDoc =
        idempotencyKey != null
        ? _paymentsRef.doc(idempotencyKey)
        : _paymentsRef.doc();
    final DocumentReference<Map<String, dynamic>> txDoc = _transactionsRef.doc(
      'cpay_${paymentDoc.id}',
    );

    await _firestore.runTransaction((Transaction tx) async {
      final DocumentSnapshot<Map<String, dynamic>> existingPay = await tx.get(
        paymentDoc,
      );
      if (existingPay.exists) return;

      final List<DocumentSnapshot<Map<String, dynamic>>> freshOrders =
          <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final DocumentReference<Map<String, dynamic>> ref in orderRefs) {
        freshOrders.add(await tx.get(ref));
      }

      final Map<String, Map<String, dynamic>> orderDataById =
          <String, Map<String, dynamic>>{};
      final Map<String, int> outstandingByOrderId = <String, int>{};
      final List<OrderBalanceInput> unpaidInputs = <OrderBalanceInput>[];

      for (final DocumentSnapshot<Map<String, dynamic>> snap in freshOrders) {
        if (!snap.exists) continue;
        final Map<String, dynamic> data = snap.data() ?? <String, dynamic>{};
        final int total = (data['totalPaise'] as num?)?.toInt() ?? 0;
        final int paid = (data['paidPaise'] as num?)?.toInt() ?? 0;
        final int due = FinanceRules.calculateOutstandingPaise(
          principalPaise: total,
          repaidPaise: paid,
        );
        if (due > 0) {
          orderDataById[snap.id] = data;
          outstandingByOrderId[snap.id] = due;
          unpaidInputs.add(
            OrderBalanceInput(
              orderId: snap.id,
              orderDate:
                  (data['orderDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
              outstandingPaise: due,
            ),
          );
        }
      }

      final List<OrderAllocationResult> allocations;
      if (manualAllocationsByOrderId != null &&
          manualAllocationsByOrderId.isNotEmpty) {
        FinanceRules.validateManualAllocations(
          paymentPaise: amountPaise,
          allocationsByOrderId: manualAllocationsByOrderId,
          outstandingByOrderId: outstandingByOrderId,
        );
        allocations = manualAllocationsByOrderId.entries
            .map(
              (MapEntry<String, int> e) =>
                  OrderAllocationResult(orderId: e.key, amountPaise: e.value),
            )
            .toList(growable: false);
      } else {
        allocations = FinanceRules.allocatePaymentFifo(
          paymentPaise: amountPaise,
          unpaidOrders: unpaidInputs,
        );
      }

      tx.set(paymentDoc, <String, dynamic>{
        'customerId': customerId,
        'customerName': customerName.trim(),
        'amountPaise': amountPaise,
        'receivedAt': Timestamp.fromDate(receivedAt),
        'paymentMethod': paymentMethod.value,
        'referenceNumber': referenceNumber.trim(),
        'note': note.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      for (final OrderAllocationResult alloc in allocations) {
        final Map<String, dynamic>? orderData = orderDataById[alloc.orderId];
        if (orderData == null) {
          throw const AppException('Selected order not found.');
        }
        final int total = (orderData['totalPaise'] as num?)?.toInt() ?? 0;
        final int currentPaid = (orderData['paidPaise'] as num?)?.toInt() ?? 0;
        final int newPaid = currentPaid + alloc.amountPaise;
        final RecordStatus newStatus = FinanceRules.deriveStatus(
          principalPaise: total,
          repaidPaise: newPaid,
        );

        final DocumentReference<Map<String, dynamic>> allocDoc = _allocationsRef
            .doc('${paymentDoc.id}_${alloc.orderId}');

        tx.set(allocDoc, <String, dynamic>{
          'paymentId': paymentDoc.id,
          'orderId': alloc.orderId,
          'customerId': customerId,
          'amountPaise': alloc.amountPaise,
          'createdAt': FieldValue.serverTimestamp(),
        });

        tx.update(_ordersRef.doc(alloc.orderId), <String, dynamic>{
          'paidPaise': newPaid,
          'status': newStatus.value,
        });
      }

      tx.set(txDoc, <String, dynamic>{
        'type': 'customer_payment',
        'amountPaise': amountPaise,
        'occurredAt': Timestamp.fromDate(receivedAt),
        'contactId': customerId,
        'contactName': customerName.trim(),
        'referenceType': 'customer',
        'referenceId': customerId,
        'paymentMethod': paymentMethod.value,
        'description': note.trim().isNotEmpty
            ? note.trim()
            : 'Payment received from $customerName',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    return paymentDoc.id;
  }
}
