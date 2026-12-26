import '../entities/transaction_entry.dart';

abstract class TransactionsRepository {
  Stream<List<TransactionEntry>> watchTransactions();
}
