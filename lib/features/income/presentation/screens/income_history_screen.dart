import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../domain/entities/income_record.dart';
import '../providers/income_providers.dart';

class IncomeHistoryScreen extends ConsumerWidget {
  const IncomeHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<IncomeRecord>> incomesAsync = ref.watch(
      incomesStreamProvider,
    );
    final FinanceColors financeColors =
        Theme.of(context).extension<FinanceColors>() ?? FinanceColors.light;

    return Scaffold(
      appBar: AppBar(title: const Text('Other Income')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/income/add'),
        icon: const Icon(Icons.add),
        label: const Text('Add Income'),
      ),
      body: incomesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object err, _) => Center(child: Text(err.toString())),
        data: (List<IncomeRecord> incomes) {
          if (incomes.isEmpty) {
            return const Center(child: Text('No other income recorded yet.'));
          }

          final int totalPaise = incomes.fold<int>(
            0,
            (int sum, IncomeRecord i) => sum + i.amountPaise,
          );

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
            itemCount: incomes.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (BuildContext context, int index) {
              if (index == 0) {
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: financeColors.receivedContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        'Total Other Income',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: financeColors.received,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatPaise(totalPaise),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: financeColors.received,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              }

              final IncomeRecord inc = incomes[index - 1];
              return Card(
                child: ListTile(
                  title: Text(
                    inc.source,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${inc.description.isNotEmpty ? '${inc.description} • ' : ''}${inc.paymentMethod.label}\n${DateFormatter.formatDate(inc.receivedAt)}',
                  ),
                  isThreeLine: true,
                  trailing: Text(
                    CurrencyFormatter.formatPaise(inc.amountPaise),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: financeColors.received,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
