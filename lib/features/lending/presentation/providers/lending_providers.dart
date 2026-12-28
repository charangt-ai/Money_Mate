import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/finance_enums.dart';
import '../../../../core/services/firebase_service.dart';
import '../../../../core/utils/finance_rules.dart';
import '../../../authentication/domain/entities/app_user.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../data/repositories/firestore_lending_repository.dart';
import '../../domain/entities/lending_record.dart';
import '../../domain/repositories/lending_repository.dart';

class _EmptyLendingRepository implements LendingRepository {
  @override
  Stream<List<LendingRecord>> watchLendings() =>
      Stream<List<LendingRecord>>.value(const <LendingRecord>[]);

  @override
  Stream<LendingRecord?> watchLending(String lendingId) =>
      Stream<LendingRecord?>.value(null);

  @override
  Stream<List<LendingRepayment>> watchRepayments(String lendingId) =>
      Stream<List<LendingRepayment>>.value(const <LendingRepayment>[]);

  @override
  Future<String> createLending({
    required String contactId,
    required String contactName,
    required int principalAmountPaise,
    required DateTime date,
    required PaymentMethod paymentMethod,
    DateTime? expectedRepaymentDate,
    String note = '',
    String? idempotencyKey,
  }) {
    throw UnimplementedError('Sign in to record lending.');
  }

  @override
  Future<RepaymentSplit> recordRepayment({
    required String lendingId,
    required int amountPaise,
    required DateTime paidAt,
    required PaymentMethod paymentMethod,
    String note = '',
    String? idempotencyKey,
  }) {
    throw UnimplementedError('Sign in to record repayment.');
  }
}

final Provider<LendingRepository> lendingRepositoryProvider =
    Provider<LendingRepository>((Ref ref) {
      final AppUser? user = ref.watch(authStateProvider).value;
      if (!FirebaseService.isInitialized || user == null) {
        return _EmptyLendingRepository();
      }
      return FirestoreLendingRepository(
        firestore: FirebaseFirestore.instance,
        userId: user.uid,
      );
    });

final StreamProvider<List<LendingRecord>> lendingsStreamProvider =
    StreamProvider<List<LendingRecord>>((Ref ref) {
      return ref.watch(lendingRepositoryProvider).watchLendings();
    });

final lendingDetailProvider = StreamProvider.family<LendingRecord?, String>((
  Ref ref,
  String id,
) {
  return ref.watch(lendingRepositoryProvider).watchLending(id);
});

final lendingRepaymentsProvider =
    StreamProvider.family<List<LendingRepayment>, String>((Ref ref, String id) {
      return ref.watch(lendingRepositoryProvider).watchRepayments(id);
    });
