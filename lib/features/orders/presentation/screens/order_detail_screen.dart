import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../domain/entities/customer_order.dart';
import '../providers/orders_providers.dart';

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<CustomerOrder?> orderAsync = ref.watch(
      orderDetailProvider(orderId),
    );
    final AsyncValue<List<OrderItem>> itemsAsync = ref.watch(
      orderItemsProvider(orderId),
    );
    final FinanceColors financeColors =
        Theme.of(context).extension<FinanceColors>() ?? FinanceColors.light;

    return Scaffold(
      appBar: AppBar(title: const Text('Order Detail')),
      body: orderAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object err, _) => Center(child: Text(err.toString())),
        data: (CustomerOrder? order) {
          if (order == null) {
            return const Center(child: Text('Order not found.'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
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
                            order.orderNumber,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          StatusBadge(status: order.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(order.customerName),
                      Text(
                        DateFormatter.formatDate(order.orderDate),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const Divider(height: 24),
                      _Row(
                        label: 'Order Total',
                        value: CurrencyFormatter.formatPaise(order.totalPaise),
                      ),
                      const SizedBox(height: 6),
                      _Row(
                        label: 'Allocated Payments',
                        value: CurrencyFormatter.formatPaise(order.paidPaise),
                        valueColor: financeColors.received,
                      ),
                      const Divider(height: 20),
                      _Row(
                        label: 'Remaining Due',
                        value: CurrencyFormatter.formatPaise(
                          order.outstandingPaise,
                        ),
                        isBold: true,
                        valueColor: order.isSettled
                            ? financeColors.received
                            : financeColors.pending,
                      ),
                      if (order.note.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 12),
                        Text(order.note),
                      ],
                    ],
                  ),
                ),
              ),
              if (!order.isSettled) ...<Widget>[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () =>
                      context.push('/customers/${order.customerId}/pay'),
                  icon: const Icon(Icons.payments_outlined),
                  label: const Text('Collect Payment'),
                ),
              ],
              const SizedBox(height: 24),
              Text(
                'Items',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              itemsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (Object err, _) => Text(err.toString()),
                data: (List<OrderItem> items) {
                  if (items.isEmpty) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Simple bill (no itemized lines).'),
                      ),
                    );
                  }
                  return Card(
                    child: Column(
                      children: items
                          .map(
                            (OrderItem item) => ListTile(
                              title: Text(item.description),
                              subtitle: Text(
                                '${item.quantity} × ${CurrencyFormatter.formatPaise(item.unitPricePaise)}',
                              ),
                              trailing: Text(
                                CurrencyFormatter.formatPaise(
                                  item.lineTotalPaise,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final TextStyle? style = isBold
        ? Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)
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
