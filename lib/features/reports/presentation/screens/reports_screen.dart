import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../authentication/domain/entities/app_user.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../../borrowing/domain/entities/borrowing_record.dart';
import '../../../borrowing/presentation/providers/borrowing_providers.dart';
import '../../../expenses/domain/entities/expense_record.dart';
import '../../../expenses/presentation/providers/expenses_providers.dart';
import '../../../income/domain/entities/income_record.dart';
import '../../../income/presentation/providers/income_providers.dart';
import '../../../lending/domain/entities/lending_record.dart';
import '../../../lending/presentation/providers/lending_providers.dart';
import '../../../orders/domain/entities/customer_order.dart';
import '../../../orders/presentation/providers/orders_providers.dart';
import '../../../transactions/domain/entities/transaction_entry.dart';
import '../../../transactions/presentation/providers/transactions_providers.dart';
import '../../domain/services/report_calculator.dart';
import '../../domain/services/report_pdf_generator.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  ReportPeriod _period = ReportPeriod.thisMonth;
  ReportDateRange? _customRange;
  bool _isExportingPdf = false;

  Future<void> _pickCustomRange() async {
    final DateTime now = DateTime.now();
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(
        start: DateTime(now.year, now.month, 1),
        end: now,
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _period = ReportPeriod.custom;
        _customRange = ReportDateRange(
          start: DateTime(
            picked.start.year,
            picked.start.month,
            picked.start.day,
          ),
          end: DateTime(
            picked.end.year,
            picked.end.month,
            picked.end.day,
            23,
            59,
            59,
            999,
          ),
        );
      });
    }
  }

  Future<void> _exportCsv(
    List<TransactionEntry> transactions,
    ReportDateRange range,
  ) async {
    final List<TransactionEntry> inRange = transactions
        .where((TransactionEntry t) => range.contains(t.occurredAt))
        .toList(growable: false);
    final String csv = ReportCalculator.exportTransactionsCsv(inRange);
    await Clipboard.setData(ClipboardData(text: csv));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Copied ${inRange.length} transaction(s) as CSV to clipboard.',
          ),
        ),
      );
    }
  }

  Future<Uint8List> _buildPdfBytes({
    required ReportDateRange range,
    required FinancialReportSummary summary,
    required List<TransactionEntry> transactions,
    AppUser? user,
  }) {
    return ReportPdfGenerator.generate(
      period: _period,
      range: range,
      summary: summary,
      transactions: transactions,
      userName: user?.fullName,
      userEmail: user?.email,
    );
  }

  Future<void> _shareOrSavePdf({
    required ReportDateRange range,
    required FinancialReportSummary summary,
    required List<TransactionEntry> transactions,
    AppUser? user,
  }) async {
    if (_isExportingPdf) return;
    setState(() => _isExportingPdf = true);
    try {
      final Uint8List bytes = await _buildPdfBytes(
        range: range,
        summary: summary,
        transactions: transactions,
        user: user,
      );
      final String filename = ReportPdfGenerator.buildFileName(range);
      await Printing.sharePdf(bytes: bytes, filename: filename);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to generate PDF: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExportingPdf = false);
      }
    }
  }

  Future<void> _previewAndPrintPdf({
    required ReportDateRange range,
    required FinancialReportSummary summary,
    required List<TransactionEntry> transactions,
    AppUser? user,
  }) async {
    if (_isExportingPdf) return;
    setState(() => _isExportingPdf = true);
    try {
      final Uint8List bytes = await _buildPdfBytes(
        range: range,
        summary: summary,
        transactions: transactions,
        user: user,
      );
      final String filename = ReportPdfGenerator.buildFileName(range);
      await Printing.layoutPdf(
        name: filename,
        onLayout: (_) async => bytes,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to preview PDF: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExportingPdf = false);
      }
    }
  }

  void _showExportOptions({
    required ReportDateRange range,
    required FinancialReportSummary summary,
    required List<TransactionEntry> transactions,
    AppUser? user,
  }) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Download Report',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_period.label} (${DateFormatter.formatDate(range.start)} – ${DateFormatter.formatDate(range.end)})',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.picture_as_pdf_outlined),
                  title: const Text('Download / Share PDF'),
                  subtitle: const Text(
                    'Full financial summary, breakdowns & transaction ledger',
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _shareOrSavePdf(
                      range: range,
                      summary: summary,
                      transactions: transactions,
                      user: user,
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.print_outlined),
                  title: const Text('Preview & Save PDF'),
                  subtitle: const Text(
                    'Inspect pages and save directly via system print dialog',
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _previewAndPrintPdf(
                      range: range,
                      summary: summary,
                      transactions: transactions,
                      user: user,
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.table_chart_outlined),
                  title: const Text('Copy CSV Statement'),
                  subtitle: const Text(
                    'Copy period transactions as CSV to clipboard',
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _exportCsv(transactions, range);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppUser? currentUser = ref.watch(authStateProvider).value;
    final List<LendingRecord> lendings =
        ref.watch(lendingsStreamProvider).value ?? const <LendingRecord>[];
    final List<BorrowingRecord> borrowings =
        ref.watch(borrowingsStreamProvider).value ?? const <BorrowingRecord>[];
    final List<CustomerOrder> orders =
        ref.watch(allOrdersStreamProvider).value ?? const <CustomerOrder>[];
    final List<ExpenseRecord> expenses =
        ref.watch(expensesStreamProvider).value ?? const <ExpenseRecord>[];
    final List<IncomeRecord> incomes =
        ref.watch(incomesStreamProvider).value ?? const <IncomeRecord>[];
    final List<TransactionEntry> transactions =
        ref.watch(transactionsStreamProvider).value ??
        const <TransactionEntry>[];

    final ReportDateRange activeRange =
        _period == ReportPeriod.custom && _customRange != null
        ? _customRange!
        : ReportDateRange.forPeriod(_period);

    final FinancialReportSummary summary = ReportCalculator.buildSummary(
      range: activeRange,
      lendings: lendings,
      borrowings: borrowings,
      orders: orders,
      expenses: expenses,
      incomes: incomes,
      transactions: transactions,
    );

    final FinanceColors financeColors =
        Theme.of(context).extension<FinanceColors>() ?? FinanceColors.light;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        actions: <Widget>[
          if (_isExportingPdf)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Download PDF / Export',
              onPressed: () => _showExportOptions(
                range: activeRange,
                summary: summary,
                transactions: transactions,
                user: currentUser,
              ),
              icon: const Icon(Icons.download_outlined),
            ),
        ],
      ),
      body: Column(
        children: <Widget>[
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: ReportPeriod.values.map((ReportPeriod p) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(p.label),
                    selected: _period == p,
                    onSelected: (_) {
                      if (p == ReportPeriod.custom) {
                        _pickCustomRange();
                      } else {
                        setState(() => _period = p);
                      }
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: <Widget>[
                Text(
                  '${DateFormatter.formatDate(activeRange.start)} – ${DateFormatter.formatDate(activeRange.end)}',
                  style: textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Cash Movement (Selected Period)',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _MetricRow(
                          label: 'Money Received',
                          value: CurrencyFormatter.formatPaise(
                            summary.moneyReceivedPaise,
                          ),
                          valueColor: financeColors.received,
                        ),
                        const SizedBox(height: 8),
                        _MetricRow(
                          label: 'Money Paid',
                          value: CurrencyFormatter.formatPaise(
                            summary.moneyPaidPaise,
                          ),
                          valueColor: financeColors.paidOrPayable,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Receivables & Payables (Current)',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _MetricRow(
                          label: 'Lending Receivable',
                          value: CurrencyFormatter.formatPaise(
                            summary.lendingReceivablePaise,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _MetricRow(
                          label: 'Customer Outstanding',
                          value: CurrencyFormatter.formatPaise(
                            summary.customerOutstandingPaise,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _MetricRow(
                          label: 'Total Receivable',
                          value: CurrencyFormatter.formatPaise(
                            summary.totalReceivablePaise,
                          ),
                          valueColor: financeColors.received,
                          isBold: true,
                        ),
                        const SizedBox(height: 6),
                        _MetricRow(
                          label: 'Total Payable (Borrowed)',
                          value: CurrencyFormatter.formatPaise(
                            summary.totalPayablePaise,
                          ),
                          valueColor: financeColors.paidOrPayable,
                        ),
                        const Divider(height: 20),
                        _MetricRow(
                          label: 'Net Receivable Position',
                          value: CurrencyFormatter.formatPaise(
                            summary.netReceivablePositionPaise,
                          ),
                          isBold: true,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Receivables represent money owed to you, not cash in hand.',
                          style: textTheme.bodySmall?.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              'Expenses by Category',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              CurrencyFormatter.formatPaise(
                                summary.totalExpensesPaise,
                              ),
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: financeColors.paidOrPayable,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (summary.expenseCategories.isEmpty)
                          const Text('No expenses in this period.')
                        else
                          ...summary.expenseCategories.map(
                            (CategoryBreakdown cat) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: <Widget>[
                                      Text(cat.categoryName),
                                      Text(
                                        '${CurrencyFormatter.formatPaise(cat.amountPaise)} (${(cat.share * 100).round()}%)',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  LinearProgressIndicator(
                                    value: cat.share,
                                    minHeight: 6,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Customer Outstanding Report',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (summary.customerDues.isEmpty)
                          const Text('No pending customer dues.')
                        else
                          ...summary.customerDues.map(
                            (CustomerDueSummary cust) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(cust.customerName),
                              trailing: Text(
                                CurrencyFormatter.formatPaise(cust.duePaise),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: financeColors.pending,
                                ),
                              ),
                              onTap: () =>
                                  context.push('/customers/${cust.customerId}'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              'Other Income',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              CurrencyFormatter.formatPaise(
                                summary.totalOtherIncomePaise,
                              ),
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: financeColors.received,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (summary.incomeBySource.isEmpty)
                          const Text('No other income in this period.')
                        else
                          ...summary.incomeBySource.map(
                            (CategoryBreakdown src) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: _MetricRow(
                                label: src.categoryName,
                                value: CurrencyFormatter.formatPaise(
                                  src.amountPaise,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final TextStyle? style = isBold
        ? Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)
        : Theme.of(context).textTheme.bodyMedium;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(label, style: style),
        Text(
          value,
          style: style?.copyWith(
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
