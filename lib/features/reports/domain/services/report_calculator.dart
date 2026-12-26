import '../../../borrowing/domain/entities/borrowing_record.dart';
import '../../../expenses/domain/entities/expense_record.dart';
import '../../../income/domain/entities/income_record.dart';
import '../../../lending/domain/entities/lending_record.dart';
import '../../../orders/domain/entities/customer_order.dart';
import '../../../transactions/domain/entities/transaction_entry.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';

enum ReportPeriod {
  today('Today'),
  thisWeek('This Week'),
  thisMonth('This Month'),
  previousMonth('Previous Month'),
  custom('Custom');

  const ReportPeriod(this.label);
  final String label;
}

class ReportDateRange {
  const ReportDateRange({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  bool contains(DateTime date) {
    return !date.isBefore(start) && !date.isAfter(end);
  }

  static ReportDateRange forPeriod(ReportPeriod period, {DateTime? now}) {
    final DateTime ref = now ?? DateTime.now();
    final DateTime todayStart = DateTime(ref.year, ref.month, ref.day);
    final DateTime todayEnd = DateTime(
      ref.year,
      ref.month,
      ref.day,
      23,
      59,
      59,
      999,
    );

    switch (period) {
      case ReportPeriod.today:
        return ReportDateRange(start: todayStart, end: todayEnd);
      case ReportPeriod.thisWeek:
        final DateTime weekStart = todayStart.subtract(
          Duration(days: ref.weekday - 1),
        );
        return ReportDateRange(start: weekStart, end: todayEnd);
      case ReportPeriod.thisMonth:
        return ReportDateRange(
          start: DateTime(ref.year, ref.month, 1),
          end: todayEnd,
        );
      case ReportPeriod.previousMonth:
        final DateTime prevMonthStart = DateTime(ref.year, ref.month - 1, 1);
        final DateTime prevMonthEnd = DateTime(
          ref.year,
          ref.month,
          0,
          23,
          59,
          59,
          999,
        );
        return ReportDateRange(start: prevMonthStart, end: prevMonthEnd);
      case ReportPeriod.custom:
        return ReportDateRange(
          start: DateTime(ref.year, ref.month, 1),
          end: todayEnd,
        );
    }
  }
}

class CategoryBreakdown {
  const CategoryBreakdown({
    required this.categoryName,
    required this.amountPaise,
    required this.share,
  });

  final String categoryName;
  final int amountPaise;
  final double share;
}

class CustomerDueSummary {
  const CustomerDueSummary({
    required this.customerId,
    required this.customerName,
    required this.duePaise,
  });

  final String customerId;
  final String customerName;
  final int duePaise;
}

class FinancialReportSummary {
  const FinancialReportSummary({
    required this.moneyReceivedPaise,
    required this.moneyPaidPaise,
    required this.lendingReceivablePaise,
    required this.customerOutstandingPaise,
    required this.borrowingPayablePaise,
    required this.totalExpensesPaise,
    required this.totalOtherIncomePaise,
    required this.expenseCategories,
    required this.customerDues,
    required this.incomeBySource,
  });

  final int moneyReceivedPaise;
  final int moneyPaidPaise;
  final int lendingReceivablePaise;
  final int customerOutstandingPaise;
  final int borrowingPayablePaise;
  final int totalExpensesPaise;
  final int totalOtherIncomePaise;
  final List<CategoryBreakdown> expenseCategories;
  final List<CustomerDueSummary> customerDues;
  final List<CategoryBreakdown> incomeBySource;

  int get totalReceivablePaise =>
      lendingReceivablePaise + customerOutstandingPaise;

  int get totalPayablePaise => borrowingPayablePaise;

  int get netReceivablePositionPaise =>
      totalReceivablePaise - totalPayablePaise;
}

/// Pure aggregation engine for MoneyMate reports and CSV exports.
class ReportCalculator {
  ReportCalculator._();

  static FinancialReportSummary buildSummary({
    required ReportDateRange range,
    required List<LendingRecord> lendings,
    required List<BorrowingRecord> borrowings,
    required List<CustomerOrder> orders,
    required List<ExpenseRecord> expenses,
    required List<IncomeRecord> incomes,
    required List<TransactionEntry> transactions,
  }) {
    final int lendingReceivable = lendings.fold<int>(
      0,
      (int sum, LendingRecord l) => sum + l.remainingPaise,
    );
    final int borrowingPayable = borrowings.fold<int>(
      0,
      (int sum, BorrowingRecord b) => sum + b.remainingPaise,
    );

    final Map<String, CustomerDueSummary> dueByCustomer =
        <String, CustomerDueSummary>{};
    int customerOutstanding = 0;
    for (final CustomerOrder order in orders) {
      final int due = order.outstandingPaise;
      customerOutstanding += due;
      if (due > 0) {
        final CustomerDueSummary? prev = dueByCustomer[order.customerId];
        dueByCustomer[order.customerId] = CustomerDueSummary(
          customerId: order.customerId,
          customerName: order.customerName,
          duePaise: (prev?.duePaise ?? 0) + due,
        );
      }
    }
    final List<CustomerDueSummary> customerDues = dueByCustomer.values.toList()
      ..sort(
        (CustomerDueSummary a, CustomerDueSummary b) =>
            b.duePaise.compareTo(a.duePaise),
      );

    final List<ExpenseRecord> rangeExpenses = expenses
        .where((ExpenseRecord e) => range.contains(e.spentAt))
        .toList(growable: false);
    final int totalExpenses = rangeExpenses.fold<int>(
      0,
      (int sum, ExpenseRecord e) => sum + e.amountPaise,
    );
    final Map<String, int> expenseMap = <String, int>{};
    for (final ExpenseRecord e in rangeExpenses) {
      expenseMap[e.categoryName] =
          (expenseMap[e.categoryName] ?? 0) + e.amountPaise;
    }
    final List<CategoryBreakdown> expenseCategories =
        expenseMap.entries
            .map(
              (MapEntry<String, int> entry) => CategoryBreakdown(
                categoryName: entry.key,
                amountPaise: entry.value,
                share: totalExpenses > 0 ? entry.value / totalExpenses : 0,
              ),
            )
            .toList()
          ..sort(
            (CategoryBreakdown a, CategoryBreakdown b) =>
                b.amountPaise.compareTo(a.amountPaise),
          );

    final List<IncomeRecord> rangeIncomes = incomes
        .where((IncomeRecord i) => range.contains(i.receivedAt))
        .toList(growable: false);
    final int totalOtherIncome = rangeIncomes.fold<int>(
      0,
      (int sum, IncomeRecord i) => sum + i.amountPaise,
    );
    final Map<String, int> incomeMap = <String, int>{};
    for (final IncomeRecord i in rangeIncomes) {
      incomeMap[i.source] = (incomeMap[i.source] ?? 0) + i.amountPaise;
    }
    final List<CategoryBreakdown> incomeBySource =
        incomeMap.entries
            .map(
              (MapEntry<String, int> entry) => CategoryBreakdown(
                categoryName: entry.key,
                amountPaise: entry.value,
                share: totalOtherIncome > 0
                    ? entry.value / totalOtherIncome
                    : 0,
              ),
            )
            .toList()
          ..sort(
            (CategoryBreakdown a, CategoryBreakdown b) =>
                b.amountPaise.compareTo(a.amountPaise),
          );

    int moneyReceived = 0;
    int moneyPaid = 0;
    for (final TransactionEntry tx in transactions) {
      if (!range.contains(tx.occurredAt)) continue;
      if (tx.type == 'lending_repayment' ||
          tx.type == 'customer_payment' ||
          tx.type == 'other_income' ||
          tx.type == 'borrowing_taken') {
        moneyReceived += tx.amountPaise;
      } else if (tx.type == 'lending_given' ||
          tx.type == 'borrowing_repayment' ||
          tx.type == 'expense') {
        moneyPaid += tx.amountPaise;
      }
    }

    return FinancialReportSummary(
      moneyReceivedPaise: moneyReceived,
      moneyPaidPaise: moneyPaid,
      lendingReceivablePaise: lendingReceivable,
      customerOutstandingPaise: customerOutstanding,
      borrowingPayablePaise: borrowingPayable,
      totalExpensesPaise: totalExpenses,
      totalOtherIncomePaise: totalOtherIncome,
      expenseCategories: expenseCategories,
      customerDues: customerDues,
      incomeBySource: incomeBySource,
    );
  }

  static String exportTransactionsCsv(List<TransactionEntry> transactions) {
    final StringBuffer buffer = StringBuffer()
      ..writeln('Date,Type,Contact/Source,Method,Amount,Description');
    for (final TransactionEntry tx in transactions) {
      final String date = DateFormatter.formatDateTime(tx.occurredAt);
      final String contact = _csvEscape(tx.contactName);
      final String desc = _csvEscape(tx.description);
      final String amount = CurrencyFormatter.formatPaise(tx.amountPaise);
      buffer.writeln(
        '"$date","${tx.typeLabel}","$contact","${tx.paymentMethod.label}","$amount","$desc"',
      );
    }
    return buffer.toString();
  }

  static String _csvEscape(String input) => input.replaceAll('"', '""');
}
