import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../domain/entities/transaction_entry.dart';
import '../providers/transactions_providers.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  String _selectedFilter = 'all';

  static const Map<String, String> _filters = <String, String>{
    'all': 'All',
    'lending_given': 'Money Given',
    'lending_repayment': 'Repayment Received',
    'borrowing_taken': 'Money Borrowed',
    'borrowing_repayment': 'Repayment Paid',
    'customer_order': 'Customer Order',
    'customer_payment': 'Customer Payment',
    'expense': 'Expense',
    'other_income': 'Other Income',
  };

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<TransactionEntry>> txAsync = ref.watch(
      transactionsStreamProvider,
    );
    final FinanceColors financeColors =
        Theme.of(context).extension<FinanceColors>() ?? FinanceColors.light;

    return Scaffold(
      appBar: AppBar(title: const Text('Transactions')),
      body: Column(
        children: <Widget>[
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: _filters.entries.map((MapEntry<String, String> entry) {
                final bool selected = _selectedFilter == entry.key;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(entry.value),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _selectedFilter = entry.key);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: txAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (Object err, _) => Center(child: Text(err.toString())),
              data: (List<TransactionEntry> all) {
                final List<TransactionEntry> filtered = _selectedFilter == 'all'
                    ? all
                    : all
                          .where(
                            (TransactionEntry t) => t.type == _selectedFilter,
                          )
                          .toList(growable: false);

                if (filtered.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No transactions found.',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (BuildContext context, int index) {
                    final TransactionEntry tx = filtered[index];
                    final Color accent = tx.isInflow
                        ? financeColors.received
                        : financeColors.paidOrPayable;
                    final Color bg = tx.isInflow
                        ? financeColors.receivedContainer
                        : financeColors.paidOrPayableContainer;

                    return Card(
                      child: ListTile(
                        onTap: () {
                          if (tx.referenceType == 'lending' &&
                              tx.referenceId.isNotEmpty) {
                            context.push('/lending/${tx.referenceId}');
                          } else if (tx.referenceType == 'borrowing' &&
                              tx.referenceId.isNotEmpty) {
                            context.push('/borrowing/${tx.referenceId}');
                          } else if (tx.referenceType == 'order' &&
                              tx.referenceId.isNotEmpty) {
                            context.push('/orders/${tx.referenceId}');
                          } else if (tx.referenceType == 'customer' &&
                              tx.referenceId.isNotEmpty) {
                            context.push('/customers/${tx.referenceId}');
                          } else if (tx.referenceType == 'expense') {
                            context.push('/expenses');
                          } else if (tx.referenceType == 'income') {
                            context.push('/income');
                          }
                        },
                        leading: CircleAvatar(
                          backgroundColor: bg,
                          child: Icon(
                            tx.isInflow
                                ? Icons.south_west_rounded
                                : Icons.north_east_rounded,
                            color: accent,
                          ),
                        ),
                        title: Text(
                          tx.typeLabel,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${tx.contactName.isNotEmpty ? '${tx.contactName} • ' : ''}${tx.paymentMethod.label}\n${DateFormatter.formatDateTime(tx.occurredAt)}',
                        ),
                        isThreeLine: true,
                        trailing: Text(
                          CurrencyFormatter.formatPaise(tx.amountPaise),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
