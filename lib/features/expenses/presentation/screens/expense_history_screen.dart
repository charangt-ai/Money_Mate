import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/finance_rules.dart';
import '../../domain/entities/expense_record.dart';
import '../providers/expenses_providers.dart';

class ExpenseHistoryScreen extends ConsumerStatefulWidget {
  const ExpenseHistoryScreen({super.key});

  @override
  ConsumerState<ExpenseHistoryScreen> createState() =>
      _ExpenseHistoryScreenState();
}

class _ExpenseHistoryScreenState extends ConsumerState<ExpenseHistoryScreen> {
  String _period = 'month';

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<ExpenseRecord>> expensesAsync = ref.watch(
      expensesStreamProvider,
    );
    final FinanceColors financeColors =
        Theme.of(context).extension<FinanceColors>() ?? FinanceColors.light;
    final DateTime now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Manage categories',
            onPressed: () => context.push('/expenses/categories'),
            icon: const Icon(Icons.category_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/expenses/add'),
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: SegmentedButton<String>(
              segments: const <ButtonSegment<String>>[
                ButtonSegment<String>(value: 'today', label: Text('Today')),
                ButtonSegment<String>(
                  value: 'month',
                  label: Text('This Month'),
                ),
                ButtonSegment<String>(value: 'all', label: Text('All')),
              ],
              selected: <String>{_period},
              onSelectionChanged: (Set<String> s) {
                setState(() => _period = s.first);
              },
            ),
          ),
          Expanded(
            child: expensesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (Object err, _) => Center(child: Text(err.toString())),
              data: (List<ExpenseRecord> all) {
                final List<ExpenseRecord> filtered = all
                    .where((ExpenseRecord e) {
                      if (_period == 'today') {
                        return FinanceRules.isSameDay(e.spentAt, now);
                      }
                      if (_period == 'month') {
                        return FinanceRules.isInMonth(
                          e.spentAt,
                          now.year,
                          now.month,
                        );
                      }
                      return true;
                    })
                    .toList(growable: false);

                final int totalPaise = filtered.fold<int>(
                  0,
                  (int sum, ExpenseRecord e) => sum + e.amountPaise,
                );

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text('No expenses recorded for this period.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                  itemCount: filtered.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (BuildContext context, int index) {
                    if (index == 0) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: financeColors.paidOrPayableContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              'Total Expenses',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    color: financeColors.paidOrPayable,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            Text(
                              CurrencyFormatter.formatPaise(totalPaise),
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: financeColors.paidOrPayable,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                      );
                    }

                    final ExpenseRecord exp = filtered[index - 1];
                    return Card(
                      child: ListTile(
                        title: Text(
                          exp.categoryName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${exp.description.isNotEmpty ? '${exp.description} • ' : ''}${exp.paymentMethod.label}\n${DateFormatter.formatDate(exp.spentAt)}',
                        ),
                        isThreeLine: true,
                        trailing: Text(
                          CurrencyFormatter.formatPaise(exp.amountPaise),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: financeColors.paidOrPayable,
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
