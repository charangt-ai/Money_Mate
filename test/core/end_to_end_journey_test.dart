import 'package:flutter_test/flutter_test.dart';
import 'package:money_mate/core/constants/finance_enums.dart';
import 'package:money_mate/features/borrowing/domain/entities/borrowing_record.dart';
import 'package:money_mate/features/expenses/domain/entities/expense_record.dart';
import 'package:money_mate/features/income/domain/entities/income_record.dart';
import 'package:money_mate/features/lending/domain/entities/lending_record.dart';
import 'package:money_mate/features/orders/domain/entities/customer_order.dart';
import 'package:money_mate/features/reports/domain/services/report_calculator.dart';
import 'package:money_mate/features/transactions/domain/entities/transaction_entry.dart';

void main() {
  test('Section 11 end-to-end journey produces exact expected balances', () {
    final DateTime today = DateTime(2026, 12, 26, 10, 0);
    final ReportDateRange range = ReportDateRange.forPeriod(
      ReportPeriod.today,
      now: today,
    );

    // 1-2: Give ₹10,000 to Rahul, Rahul returns ₹5,000
    final List<LendingRecord> lendings = <LendingRecord>[
      LendingRecord(
        id: 'l1',
        contactId: 'c-rahul',
        contactName: 'Rahul',
        principalAmountPaise: 1000000,
        repaidAmountPaise: 500000,
        date: today,
        paymentMethod: PaymentMethod.upi,
        status: RecordStatus.partiallyPaid,
      ),
    ];

    // 3-4: Borrow ₹15,000 from Arjun, repay ₹5,000
    final List<BorrowingRecord> borrowings = <BorrowingRecord>[
      BorrowingRecord(
        id: 'b1',
        contactId: 'c-arjun',
        contactName: 'Arjun',
        principalAmountPaise: 1500000,
        repaidAmountPaise: 500000,
        date: today,
        paymentMethod: PaymentMethod.cash,
        status: RecordStatus.partiallyPaid,
      ),
    ];

    // 5-7: Kumar Stores Order 001 (₹10,000, paid ₹5,000) + Order 002 (₹3,000, paid ₹0)
    final List<CustomerOrder> orders = <CustomerOrder>[
      CustomerOrder(
        id: 'o1',
        customerId: 'c-kumar',
        customerName: 'Kumar Stores',
        orderNumber: 'ORD-001',
        orderDate: today,
        subtotalPaise: 1000000,
        discountPaise: 0,
        taxPaise: 0,
        totalPaise: 1000000,
        paidPaise: 500000,
        status: RecordStatus.partiallyPaid,
      ),
      CustomerOrder(
        id: 'o2',
        customerId: 'c-kumar',
        customerName: 'Kumar Stores',
        orderNumber: 'ORD-002',
        orderDate: today,
        subtotalPaise: 300000,
        discountPaise: 0,
        taxPaise: 0,
        totalPaise: 300000,
        paidPaise: 0,
        status: RecordStatus.unpaid,
      ),
    ];

    // 8: Food expense ₹200
    final List<ExpenseRecord> expenses = <ExpenseRecord>[
      ExpenseRecord(
        id: 'e1',
        amountPaise: 20000,
        categoryId: 'food',
        categoryName: 'Food',
        spentAt: today,
        paymentMethod: PaymentMethod.cash,
      ),
    ];

    final List<TransactionEntry> transactions = <TransactionEntry>[
      TransactionEntry(
        id: 't1',
        type: 'lending_given',
        amountPaise: 1000000,
        occurredAt: today,
        paymentMethod: PaymentMethod.upi,
        contactName: 'Rahul',
      ),
      TransactionEntry(
        id: 't2',
        type: 'lending_repayment',
        amountPaise: 500000,
        occurredAt: today,
        paymentMethod: PaymentMethod.upi,
        contactName: 'Rahul',
      ),
      TransactionEntry(
        id: 't3',
        type: 'borrowing_taken',
        amountPaise: 1500000,
        occurredAt: today,
        paymentMethod: PaymentMethod.cash,
        contactName: 'Arjun',
      ),
      TransactionEntry(
        id: 't4',
        type: 'borrowing_repayment',
        amountPaise: 500000,
        occurredAt: today,
        paymentMethod: PaymentMethod.cash,
        contactName: 'Arjun',
      ),
      TransactionEntry(
        id: 't5',
        type: 'customer_order',
        amountPaise: 1000000,
        occurredAt: today,
        paymentMethod: PaymentMethod.cash,
        contactName: 'Kumar Stores',
      ),
      TransactionEntry(
        id: 't6',
        type: 'customer_payment',
        amountPaise: 500000,
        occurredAt: today,
        paymentMethod: PaymentMethod.cash,
        contactName: 'Kumar Stores',
      ),
      TransactionEntry(
        id: 't7',
        type: 'customer_order',
        amountPaise: 300000,
        occurredAt: today,
        paymentMethod: PaymentMethod.cash,
        contactName: 'Kumar Stores',
      ),
      TransactionEntry(
        id: 't8',
        type: 'expense',
        amountPaise: 20000,
        occurredAt: today,
        paymentMethod: PaymentMethod.cash,
        contactName: 'Food',
      ),
    ];

    final FinancialReportSummary summary = ReportCalculator.buildSummary(
      range: range,
      lendings: lendings,
      borrowings: borrowings,
      orders: orders,
      expenses: expenses,
      incomes: const <IncomeRecord>[],
      transactions: transactions,
    );

    expect(summary.lendingReceivablePaise, 500000); // ₹5,000
    expect(summary.customerOutstandingPaise, 800000); // ₹8,000
    expect(summary.totalReceivablePaise, 1300000); // ₹13,000
    expect(summary.totalPayablePaise, 1000000); // ₹10,000
    expect(summary.netReceivablePositionPaise, 300000); // ₹3,000
    expect(summary.totalExpensesPaise, 20000); // ₹200
    expect(summary.totalOtherIncomePaise, 0); // ₹0 (no double-counting!)

    // Cash received: ₹5,000 (Rahul) + ₹15,000 (Arjun loan) + ₹5,000 (Kumar) = ₹25,000
    expect(summary.moneyReceivedPaise, 2500000);
    // Cash paid: ₹10,000 (Rahul) + ₹5,000 (Arjun) + ₹200 (Food) = ₹15,200
    expect(summary.moneyPaidPaise, 1520000);

    final String csv = ReportCalculator.exportTransactionsCsv(transactions);
    expect(csv, contains('Date,Type,Contact/Source,Method,Amount,Description'));
    expect(csv, contains('Kumar Stores'));
  });
}
