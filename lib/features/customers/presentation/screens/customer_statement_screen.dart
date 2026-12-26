import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../contacts/domain/entities/contact.dart';
import '../../../contacts/presentation/providers/contacts_providers.dart';
import '../../../orders/domain/entities/customer_order.dart';
import '../../../orders/presentation/providers/orders_providers.dart';
import '../../../payments/domain/entities/customer_payment.dart';
import '../../../payments/presentation/providers/payments_providers.dart';

class CustomerStatementScreen extends ConsumerWidget {
  const CustomerStatementScreen({super.key, required this.customerId});

  final String customerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Contact> contacts =
        ref.watch(contactsStreamProvider).value ?? const <Contact>[];
    final Contact? customer = contacts
        .where((Contact c) => c.id == customerId)
        .firstOrNull;
    final List<CustomerOrder> orders =
        ref.watch(customerOrdersStreamProvider(customerId)).value ??
        const <CustomerOrder>[];
    final List<CustomerPayment> payments =
        ref.watch(customerPaymentsStreamProvider(customerId)).value ??
        const <CustomerPayment>[];

    final FinanceColors financeColors =
        Theme.of(context).extension<FinanceColors>() ?? FinanceColors.light;

    final List<_StatementRow> entries = <_StatementRow>[
      ...orders.map(
        (CustomerOrder o) => _StatementRow(
          date: o.orderDate,
          title: 'Order ${o.orderNumber}',
          subtitle: o.note.isNotEmpty ? o.note : 'Sales bill',
          amountPaise: o.totalPaise,
          isCredit: false,
        ),
      ),
      ...payments.map(
        (CustomerPayment p) => _StatementRow(
          date: p.receivedAt,
          title: 'Payment (${p.paymentMethod.label})',
          subtitle: p.note.isNotEmpty ? p.note : 'Payment received',
          amountPaise: p.amountPaise,
          isCredit: true,
        ),
      ),
    ]..sort((_StatementRow a, _StatementRow b) => a.date.compareTo(b.date));

    int runningBalance = 0;
    final List<(_StatementRow, int)> rowsWithBalance = <(_StatementRow, int)>[];
    for (final _StatementRow row in entries) {
      runningBalance += row.isCredit ? -row.amountPaise : row.amountPaise;
      rowsWithBalance.add((row, runningBalance));
    }

    return Scaffold(
      appBar: AppBar(title: Text('${customer?.name ?? 'Customer'} Statement')),
      body: rowsWithBalance.isEmpty
          ? const Center(child: Text('No statement entries yet.'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: rowsWithBalance.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (BuildContext context, int index) {
                final (_StatementRow row, int balance) =
                    rowsWithBalance[rowsWithBalance.length - 1 - index];
                final Color amountColor = row.isCredit
                    ? financeColors.received
                    : financeColors.paidOrPayable;

                return Card(
                  child: ListTile(
                    title: Text(
                      row.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${DateFormatter.formatDate(row.date)} • ${row.subtitle}\nBalance: ${CurrencyFormatter.formatPaise(balance)}',
                    ),
                    isThreeLine: true,
                    trailing: Text(
                      '${row.isCredit ? '-' : '+'}${CurrencyFormatter.formatPaise(row.amountPaise)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: amountColor,
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _StatementRow {
  const _StatementRow({
    required this.date,
    required this.title,
    required this.subtitle,
    required this.amountPaise,
    required this.isCredit,
  });

  final DateTime date;
  final String title;
  final String subtitle;
  final int amountPaise;
  final bool isCredit;
}
