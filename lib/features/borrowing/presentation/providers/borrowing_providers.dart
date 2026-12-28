import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/finance_enums.dart';
import '../../../../core/services/firebase_service.dart';
import '../../../../core/utils/finance_rules.dart';
import '../../../authentication/domain/entities/app_user.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../data/repositories/firestore_borrowing_repository.dart';
import '../../domain/entities/borrowing_record.dart';
import '../../domain/repositories/borrowing_repository.dart';

class _EmptyBorrowingRepository implements BorrowingRepository {
  @override
  Stream<List<BorrowingRecord>> watchBorrowings() =>
      Stream<List<BorrowingRecord>>.value(const <BorrowingRecord>[]);

  @override
  Stream<BorrowingRecord?> watchBorrowing(String borrowingId) =>
      Stream<BorrowingRecord?>.value(null);

  @override
  Stream<List<BorrowingRepayment>> watchRepayments(String borrowingId) =>
      Stream<List<BorrowingRepayment>>.value(const <BorrowingRepayment>[]);

  @override
  Future<String> createBorrowing({
    required String contactId,
    required String contactName,
    required int principalAmountPaise,
    required DateTime date,
    required PaymentMethod paymentMethod,
    DateTime? expectedRepaymentDate,
    String note = '',
    String? idempotencyKey,
  }) {
    throw UnimplementedError('Sign in to record borrowing.');
  }

  @override
  Future<RepaymentSplit> recordRepayment({
    required String borrowingId,
    required int amountPaise,
    required DateTime paidAt,
    required PaymentMethod paymentMethod,
    String note = '',
    String? idempotencyKey,
  }) {
    throw UnimplementedError('Sign in to record repayment.');
  }
}

final Provider<BorrowingRepository> borrowingRepositoryProvider =
    Provider<BorrowingRepository>((Ref ref) {
      final AppUser? user = ref.watch(authStateProvider).value;
      if (!FirebaseService.isInitialized || user == null) {
        return _EmptyBorrowingRepository();
      }
      return FirestoreBorrowingRepository(
        firestore: FirebaseFirestore.instance,
        userId: user.uid,
      );
    });

final StreamProvider<List<BorrowingRecord>> borrowingsStreamProvider =
    StreamProvider<List<BorrowingRecord>>((Ref ref) {
      return ref.watch(borrowingRepositoryProvider).watchBorrowings();
    });

final borrowingDetailProvider = StreamProvider.family<BorrowingRecord?, String>(
  (Ref ref, String id) {
    return ref.watch(borrowingRepositoryProvider).watchBorrowing(id);
  },
);

final borrowingRepaymentsProvider =
    StreamProvider.family<List<BorrowingRepayment>, String>((
      Ref ref,
      String id,
    ) {
      return ref.watch(borrowingRepositoryProvider).watchRepayments(id);
    });
