import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:money_mate/core/constants/finance_enums.dart';
import 'package:money_mate/features/reports/domain/services/report_calculator.dart';
import 'package:money_mate/features/reports/domain/services/report_pdf_generator.dart';
import 'package:money_mate/features/transactions/domain/entities/transaction_entry.dart';

void main() {
  test('ReportPdfGenerator.buildFileName formats date range cleanly', () {
    final ReportDateRange range = ReportDateRange(
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 26, 23, 59, 59),
    );
    expect(
      ReportPdfGenerator.buildFileName(range),
      'MoneyMate_Report_2026-12-01_to_2026-12-26.pdf',
    );
  });

  test('ReportPdfGenerator.generate builds valid PDF bytes with data', () async {
    final ReportDateRange range = ReportDateRange(
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 26, 23, 59, 59),
    );
    const FinancialReportSummary summary = FinancialReportSummary(
      moneyReceivedPaise: 1500000,
      moneyPaidPaise: 450000,
      lendingReceivablePaise: 800000,
      customerOutstandingPaise: 320000,
      borrowingPayablePaise: 200000,
      totalExpensesPaise: 450000,
      totalOtherIncomePaise: 150000,
      expenseCategories: <CategoryBreakdown>[
        CategoryBreakdown(
          categoryName: 'Supplies',
          amountPaise: 300000,
          share: 2 / 3,
        ),
        CategoryBreakdown(
          categoryName: 'Travel',
          amountPaise: 150000,
          share: 1 / 3,
        ),
      ],
      customerDues: <CustomerDueSummary>[
        CustomerDueSummary(
          customerId: 'c1',
          customerName: 'Asha Traders',
          duePaise: 320000,
        ),
      ],
      incomeBySource: <CategoryBreakdown>[
        CategoryBreakdown(
          categoryName: 'Commission',
          amountPaise: 150000,
          share: 1.0,
        ),
      ],
    );
    final List<TransactionEntry> transactions = <TransactionEntry>[
      TransactionEntry(
        id: 't1',
        type: 'customer_payment',
        amountPaise: 500000,
        occurredAt: DateTime(2026, 12, 20, 14, 30),
        paymentMethod: PaymentMethod.upi,
        contactName: 'Asha Traders',
        description: 'Invoice #104',
      ),
      TransactionEntry(
        id: 't2',
        type: 'expense',
        amountPaise: 300000,
        occurredAt: DateTime(2026, 12, 18, 10, 15),
        paymentMethod: PaymentMethod.cash,
        contactName: 'Supplies',
        description: 'Packaging materials',
      ),
    ];

    final Uint8List bytes = await ReportPdfGenerator.generate(
      period: ReportPeriod.thisMonth,
      range: range,
      summary: summary,
      transactions: transactions,
      userName: 'Charan',
      userEmail: 'charan@example.com',
    );

    expect(bytes.length, greaterThan(500));
    expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
  });
}
