import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/firebase_service.dart';
import '../../../authentication/domain/entities/app_user.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../data/repositories/firestore_transactions_repository.dart';
import '../../domain/entities/transaction_entry.dart';
import '../../domain/repositories/transactions_repository.dart';

class _EmptyTransactionsRepository implements TransactionsRepository {
  @override
  Stream<List<TransactionEntry>> watchTransactions() =>
      Stream<List<TransactionEntry>>.value(const <TransactionEntry>[]);
}

final Provider<TransactionsRepository> transactionsRepositoryProvider =
    Provider<TransactionsRepository>((Ref ref) {
      final AppUser? user = ref.watch(authStateProvider).value;
      if (!FirebaseService.isInitialized || user == null) {
        return _EmptyTransactionsRepository();
      }
      return FirestoreTransactionsRepository(
        firestore: FirebaseFirestore.instance,
        userId: user.uid,
      );
    });

final StreamProvider<List<TransactionEntry>> transactionsStreamProvider =
    StreamProvider<List<TransactionEntry>>((Ref ref) {
      return ref.watch(transactionsRepositoryProvider).watchTransactions();
    });
