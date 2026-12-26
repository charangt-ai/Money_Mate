import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../transactions/domain/entities/transaction_entry.dart';
import 'report_calculator.dart';

/// Generates a multi-page, print-ready PDF financial statement for [ReportsScreen].
class ReportPdfGenerator {
  ReportPdfGenerator._();

  static const PdfColor _primaryColor = PdfColor.fromInt(0xFF0F766E);
  static const PdfColor _primaryLight = PdfColor.fromInt(0xFFE6F4F1);
  static const PdfColor _receivedColor = PdfColor.fromInt(0xFF15803D);
  static const PdfColor _paidColor = PdfColor.fromInt(0xFFB91C1C);
  static const PdfColor _pendingColor = PdfColor.fromInt(0xFFB45309);
  static const PdfColor _borderColor = PdfColor.fromInt(0xFFE2E8F0);
  static const PdfColor _surfaceAlt = PdfColor.fromInt(0xFFF8FAFC);
  static const PdfColor _textDark = PdfColor.fromInt(0xFF0F172A);
  static const PdfColor _textMuted = PdfColor.fromInt(0xFF64748B);

  /// Builds a clean filename for the exported PDF, e.g.
  /// `MoneyMate_Report_2026-12-01_to_2026-12-26.pdf`.
  static String buildFileName(ReportDateRange range) {
    final DateFormat df = DateFormat('yyyy-MM-dd');
    return 'MoneyMate_Report_${df.format(range.start)}_to_${df.format(range.end)}.pdf';
  }

  /// Generates the PDF bytes for the given report [summary], [range], and [transactions].
  static Future<Uint8List> generate({
    required ReportPeriod period,
    required ReportDateRange range,
    required FinancialReportSummary summary,
    required List<TransactionEntry> transactions,
    String? userName,
    String? userEmail,
  }) async {
    final ({pw.ThemeData theme, bool supportsRupeeGlyph}) fontSetup =
        await _loadTheme();

    String money(int paise) {
      final String formatted = CurrencyFormatter.formatPaise(paise);
      return fontSetup.supportsRupeeGlyph
          ? formatted
          : formatted.replaceAll(AppConstants.currencySymbol, 'Rs. ');
    }

    final List<TransactionEntry> rangeTransactions =
        transactions
            .where((TransactionEntry t) => range.contains(t.occurredAt))
            .toList()
          ..sort(
            (TransactionEntry a, TransactionEntry b) =>
                b.occurredAt.compareTo(a.occurredAt),
          );

    final int netCashFlowPaise =
        summary.moneyReceivedPaise - summary.moneyPaidPaise;

    final pw.Document doc = pw.Document(
      title: '${AppConstants.appName} Financial Report',
      author: userName?.trim().isNotEmpty == true
          ? userName!.trim()
          : AppConstants.appName,
      theme: fontSetup.theme,
    );

    final DateTime generatedAt = DateTime.now();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 32, 32, 36),
        header: (pw.Context context) {
          if (context.pageNumber == 1) {
            return pw.SizedBox.shrink();
          }
          return pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 12),
            padding: const pw.EdgeInsets.only(bottom: 6),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: _borderColor, width: 0.75),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: <pw.Widget>[
                pw.Text(
                  '${AppConstants.appName} — Financial Statement',
                  style: const pw.TextStyle(fontSize: 9, color: _textMuted),
                ),
                pw.Text(
                  '${DateFormatter.formatDate(range.start)} - ${DateFormatter.formatDate(range.end)}',
                  style: const pw.TextStyle(fontSize: 9, color: _textMuted),
                ),
              ],
            ),
          );
        },
        footer: (pw.Context context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 12),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: _borderColor, width: 0.75),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: <pw.Widget>[
              pw.Text(
                'Generated ${DateFormatter.formatDateTime(generatedAt)} • Currency: INR',
                style: const pw.TextStyle(fontSize: 8.5, color: _textMuted),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 8.5, color: _textMuted),
              ),
            ],
          ),
        ),
        build: (pw.Context context) => <pw.Widget>[
          _buildHeader(
            period: period,
            range: range,
            generatedAt: generatedAt,
            userName: userName,
            userEmail: userEmail,
          ),
          pw.SizedBox(height: 16),
          _buildSectionTitle('Executive Summary'),
          pw.SizedBox(height: 8),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Expanded(
                child: _buildSummaryBox(
                  title: 'Cash Movement (${period.label})',
                  rows: <_PdfMetric>[
                    _PdfMetric(
                      'Money Received',
                      money(summary.moneyReceivedPaise),
                      color: _receivedColor,
                    ),
                    _PdfMetric(
                      'Money Paid',
                      money(summary.moneyPaidPaise),
                      color: _paidColor,
                    ),
                    _PdfMetric(
                      'Net Cash Flow',
                      money(netCashFlowPaise),
                      color: netCashFlowPaise >= 0
                          ? _receivedColor
                          : _paidColor,
                      isBold: true,
                      showTopDivider: true,
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: _buildSummaryBox(
                  title: 'Receivables & Payables (Current)',
                  rows: <_PdfMetric>[
                    _PdfMetric(
                      'Lending Receivable',
                      money(summary.lendingReceivablePaise),
                    ),
                    _PdfMetric(
                      'Customer Outstanding',
                      money(summary.customerOutstandingPaise),
                    ),
                    _PdfMetric(
                      'Total Receivable',
                      money(summary.totalReceivablePaise),
                      color: _receivedColor,
                      isBold: true,
                    ),
                    _PdfMetric(
                      'Total Payable (Borrowed)',
                      money(summary.totalPayablePaise),
                      color: _paidColor,
                    ),
                    _PdfMetric(
                      'Net Receivable Position',
                      money(summary.netReceivablePositionPaise),
                      isBold: true,
                      showTopDivider: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Note: Receivables represent money owed to you, not cash in hand.',
            style: const pw.TextStyle(fontSize: 8.5, color: _textMuted),
          ),
          pw.SizedBox(height: 16),
          _buildSectionTitle(
            'Expenses by Category',
            trailing: 'Total: ${money(summary.totalExpensesPaise)}',
            trailingColor: _paidColor,
          ),
          pw.SizedBox(height: 6),
          if (summary.expenseCategories.isEmpty)
            _buildEmptyBox('No expenses recorded in this period.')
          else
            _buildSimpleTable(
              headers: const <String>['Category', 'Amount', 'Share'],
              alignments: const <int, pw.Alignment>{
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
                2: pw.Alignment.centerRight,
              },
              rows: <List<String>>[
                ...summary.expenseCategories.map(
                  (CategoryBreakdown c) => <String>[
                    c.categoryName,
                    money(c.amountPaise),
                    '${(c.share * 100).toStringAsFixed(1)}%',
                  ],
                ),
                <String>[
                  'Total Expenses',
                  money(summary.totalExpensesPaise),
                  '100%',
                ],
              ],
              highlightLastRow: true,
            ),
          pw.SizedBox(height: 16),
          _buildSectionTitle(
            'Customer Outstanding Report',
            trailing: 'Total Due: ${money(summary.customerOutstandingPaise)}',
            trailingColor: _pendingColor,
          ),
          pw.SizedBox(height: 6),
          if (summary.customerDues.isEmpty)
            _buildEmptyBox('No pending customer dues.')
          else
            _buildSimpleTable(
              headers: const <String>['Customer', 'Outstanding Due'],
              alignments: const <int, pw.Alignment>{
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
              },
              rows: <List<String>>[
                ...summary.customerDues.map(
                  (CustomerDueSummary c) => <String>[
                    c.customerName,
                    money(c.duePaise),
                  ],
                ),
                <String>[
                  'Total Customer Outstanding',
                  money(summary.customerOutstandingPaise),
                ],
              ],
              highlightLastRow: true,
            ),
          pw.SizedBox(height: 16),
          _buildSectionTitle(
            'Other Income by Source',
            trailing: 'Total: ${money(summary.totalOtherIncomePaise)}',
            trailingColor: _receivedColor,
          ),
          pw.SizedBox(height: 6),
          if (summary.incomeBySource.isEmpty)
            _buildEmptyBox('No other income recorded in this period.')
          else
            _buildSimpleTable(
              headers: const <String>['Source', 'Amount', 'Share'],
              alignments: const <int, pw.Alignment>{
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
                2: pw.Alignment.centerRight,
              },
              rows: <List<String>>[
                ...summary.incomeBySource.map(
                  (CategoryBreakdown s) => <String>[
                    s.categoryName,
                    money(s.amountPaise),
                    '${(s.share * 100).toStringAsFixed(1)}%',
                  ],
                ),
                <String>[
                  'Total Other Income',
                  money(summary.totalOtherIncomePaise),
                  '100%',
                ],
              ],
              highlightLastRow: true,
            ),
          pw.SizedBox(height: 18),
          _buildSectionTitle(
            'Transaction Ledger (${rangeTransactions.length})',
            trailing: period.label,
          ),
          pw.SizedBox(height: 6),
          if (rangeTransactions.isEmpty)
            _buildEmptyBox('No transactions recorded in this period.')
          else
            _buildTransactionsTable(rangeTransactions, money),
        ],
      ),
    );

    return doc.save();
  }

  static Future<({pw.ThemeData theme, bool supportsRupeeGlyph})>
  _loadTheme() async {
    try {
      final pw.Font regular = await PdfGoogleFonts.notoSansRegular().timeout(
        const Duration(seconds: 4),
      );
      final pw.Font bold = await PdfGoogleFonts.notoSansBold().timeout(
        const Duration(seconds: 4),
      );
      return (
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        supportsRupeeGlyph: true,
      );
    } catch (_) {
      return (theme: pw.ThemeData.base(), supportsRupeeGlyph: false);
    }
  }

  static pw.Widget _buildHeader({
    required ReportPeriod period,
    required ReportDateRange range,
    required DateTime generatedAt,
    String? userName,
    String? userEmail,
  }) {
    final bool hasUser =
        (userName != null && userName.trim().isNotEmpty) ||
        (userEmail != null && userEmail.trim().isNotEmpty);

    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: _primaryLight,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: _primaryColor, width: 0.8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Text(
                AppConstants.appName,
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: _primaryColor,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Financial Statement & Ledger Report',
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: _textDark,
                ),
              ),
              if (hasUser) ...<pw.Widget>[
                pw.SizedBox(height: 6),
                pw.Text(
                  <String>[
                    if (userName != null && userName.trim().isNotEmpty)
                      userName.trim(),
                    if (userEmail != null && userEmail.trim().isNotEmpty)
                      userEmail.trim(),
                  ].join(' • '),
                  style: const pw.TextStyle(fontSize: 9, color: _textMuted),
                ),
              ],
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: <pw.Widget>[
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: pw.BoxDecoration(
                  color: _primaryColor,
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(
                  period.label,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Text(
                '${DateFormatter.formatDate(range.start)} - ${DateFormatter.formatDate(range.end)}',
                style: pw.TextStyle(
                  fontSize: 9.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _textDark,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Generated: ${DateFormatter.formatDateTime(generatedAt)}',
                style: const pw.TextStyle(fontSize: 8.5, color: _textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSectionTitle(
    String title, {
    String? trailing,
    PdfColor? trailingColor,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: <pw.Widget>[
        pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: _textDark,
          ),
        ),
        if (trailing != null)
          pw.Text(
            trailing,
            style: pw.TextStyle(
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
              color: trailingColor ?? _textMuted,
            ),
          ),
      ],
    );
  }

  static pw.Widget _buildSummaryBox({
    required String title,
    required List<_PdfMetric> rows,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: _borderColor, width: 0.8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: _primaryColor,
            ),
          ),
          pw.SizedBox(height: 8),
          ...rows.map((_PdfMetric m) {
            final pw.TextStyle labelStyle = pw.TextStyle(
              fontSize: 9,
              fontWeight: m.isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: _textDark,
            );
            final pw.TextStyle valueStyle = pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: m.color ?? _textDark,
            );
            return pw.Column(
              children: <pw.Widget>[
                if (m.showTopDivider)
                  pw.Container(
                    margin: const pw.EdgeInsets.symmetric(vertical: 4),
                    height: 0.6,
                    color: _borderColor,
                  ),
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 2),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: <pw.Widget>[
                      pw.Text(m.label, style: labelStyle),
                      pw.Text(m.value, style: valueStyle),
                    ],
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  static pw.Widget _buildEmptyBox(String message) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: _surfaceAlt,
        borderRadius: pw.BorderRadius.circular(4),
        border: pw.Border.all(color: _borderColor, width: 0.6),
      ),
      child: pw.Text(
        message,
        style: const pw.TextStyle(fontSize: 9, color: _textMuted),
      ),
    );
  }

  static pw.Widget _buildSimpleTable({
    required List<String> headers,
    required List<List<String>> rows,
    required Map<int, pw.Alignment> alignments,
    bool highlightLastRow = false,
  }) {
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      border: pw.TableBorder.all(color: _borderColor, width: 0.5),
      headerStyle: pw.TextStyle(
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(color: _primaryColor),
      cellStyle: const pw.TextStyle(fontSize: 9, color: _textDark),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      cellAlignments: alignments,
      oddRowDecoration: const pw.BoxDecoration(color: _surfaceAlt),
      rowDecoration: highlightLastRow
          ? const pw.BoxDecoration(color: PdfColors.white)
          : null,
    );
  }

  static pw.Widget _buildTransactionsTable(
    List<TransactionEntry> transactions,
    String Function(int paise) money,
  ) {
    final List<pw.TableRow> tableRows = <pw.TableRow>[
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: _primaryColor),
        repeat: true,
        children: const <String>[
          'Date',
          'Type',
          'Contact / Source',
          'Method',
          'Amount',
          'Description',
        ].map((String h) => _headerCell(h)).toList(),
      ),
    ];

    for (int i = 0; i < transactions.length; i++) {
      final TransactionEntry tx = transactions[i];
      final bool isEven = i.isEven;
      final String sign = tx.isInflow ? '+' : '-';
      final PdfColor amountColor = tx.isInflow ? _receivedColor : _paidColor;

      tableRows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: isEven ? PdfColors.white : _surfaceAlt,
          ),
          children: <pw.Widget>[
            _bodyCell(DateFormatter.formatDateTime(tx.occurredAt)),
            _bodyCell(tx.typeLabel),
            _bodyCell(tx.contactName.isEmpty ? '-' : tx.contactName),
            _bodyCell(tx.paymentMethod.label),
            _bodyCell(
              '$sign${money(tx.amountPaise)}',
              alignRight: true,
              color: amountColor,
              bold: true,
            ),
            _bodyCell(tx.description.isEmpty ? '-' : tx.description),
          ],
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _borderColor, width: 0.5),
      columnWidths: const <int, pw.TableColumnWidth>{
        0: pw.FlexColumnWidth(2.2),
        1: pw.FlexColumnWidth(1.8),
        2: pw.FlexColumnWidth(1.8),
        3: pw.FlexColumnWidth(1.1),
        4: pw.FlexColumnWidth(1.5),
        5: pw.FlexColumnWidth(2.2),
      },
      children: tableRows,
    );
  }

  static pw.Widget _headerCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
      ),
    );
  }

  static pw.Widget _bodyCell(
    String text, {
    bool alignRight = false,
    PdfColor? color,
    bool bold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Align(
        alignment: alignRight
            ? pw.Alignment.centerRight
            : pw.Alignment.centerLeft,
        child: pw.Text(
          text,
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: color ?? _textDark,
          ),
        ),
      ),
    );
  }
}

class _PdfMetric {
  const _PdfMetric(
    this.label,
    this.value, {
    this.color,
    this.isBold = false,
    this.showTopDivider = false,
  });

  final String label;
  final String value;
  final PdfColor? color;
  final bool isBold;
  final bool showTopDivider;
}
