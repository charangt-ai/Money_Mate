import '../../../../core/constants/finance_enums.dart';
import '../entities/income_record.dart';

abstract class IncomeRepository {
  Stream<List<IncomeRecord>> watchIncomes();

  Future<String> createIncome({
    required int amountPaise,
    required String source,
    required DateTime receivedAt,
    required PaymentMethod paymentMethod,
    String description = '',
    String? idempotencyKey,
  });
}
