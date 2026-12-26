import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/finance_enums.dart';
import '../../../../core/services/firebase_service.dart';
import '../../../authentication/domain/entities/app_user.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../data/repositories/firestore_income_repository.dart';
import '../../domain/entities/income_record.dart';
import '../../domain/repositories/income_repository.dart';

class _EmptyIncomeRepository implements IncomeRepository {
  @override
  Stream<List<IncomeRecord>> watchIncomes() =>
      Stream<List<IncomeRecord>>.value(const <IncomeRecord>[]);

  @override
  Future<String> createIncome({
    required int amountPaise,
    required String source,
    required DateTime receivedAt,
    required PaymentMethod paymentMethod,
    String description = '',
    String? idempotencyKey,
  }) {
    throw UnimplementedError('Sign in to record income.');
  }
}

final Provider<IncomeRepository> incomeRepositoryProvider =
    Provider<IncomeRepository>((Ref ref) {
      final AppUser? user = ref.watch(authStateProvider).value;
      if (!FirebaseService.isInitialized || user == null) {
        return _EmptyIncomeRepository();
      }
      return FirestoreIncomeRepository(
        firestore: FirebaseFirestore.instance,
        userId: user.uid,
      );
    });

final StreamProvider<List<IncomeRecord>> incomesStreamProvider =
    StreamProvider<List<IncomeRecord>>((Ref ref) {
      return ref.watch(incomeRepositoryProvider).watchIncomes();
    });
