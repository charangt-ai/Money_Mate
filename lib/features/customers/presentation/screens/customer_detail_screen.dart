import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../contacts/domain/entities/contact.dart';
import '../../../contacts/presentation/providers/contacts_providers.dart';
import '../../../orders/domain/entities/customer_order.dart';
import '../../../orders/presentation/providers/orders_providers.dart';
import '../../../payments/domain/entities/customer_payment.dart';
import '../../../payments/presentation/providers/payments_providers.dart';

class CustomerDetailScreen extends ConsumerWidget {
  const CustomerDetailScreen({super.key, required this.customerId});

  final String customerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Contact> contacts =
        ref.watch(contactsStreamProvider).value ?? const <Contact>[];
    final Contact? customer = contacts
        .where((Contact c) => c.id == customerId)
        .firstOrNull;
    final AsyncValue<List<CustomerOrder>> ordersAsync = ref.watch(
      customerOrdersStreamProvider(customerId),
    );
    final AsyncValue<List<CustomerPayment>> paymentsAsync = ref.watch(
      customerPaymentsStreamProvider(customerId),
    );

    final FinanceColors financeColors =
        Theme.of(context).extension<FinanceColors>() ?? FinanceColors.light;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final List<CustomerOrder> orders =
        ordersAsync.value ?? const <CustomerOrder>[];
    final int totalOutstanding = orders.fold<int>(
      0,
      (int sum, CustomerOrder o) => sum + o.outstandingPaise,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(customer?.name ?? 'Customer'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Statement',
            onPressed: () => context.push('/customers/$customerId/statement'),
            icon: const Icon(Icons.description_outlined),
          ),
          IconButton(
            tooltip: 'Edit customer',
            onPressed: () => context.push('/customers/$customerId/edit'),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    customer?.name ?? 'Customer',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (customer != null &&
                      customer.phone.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(customer.phone, style: textTheme.bodyMedium),
                  ],
                  if (customer != null &&
                      customer.address.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(customer.address, style: textTheme.bodySmall),
                  ],
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        'Total Outstanding',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatPaise(totalOutstanding),
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: totalOutstanding > 0
                              ? financeColors.pending
                              : financeColors.received,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: () =>
                      context.push('/customers/$customerId/orders/new'),
                  icon: const Icon(Icons.add_shopping_cart_outlined),
                  label: const Text('New Order'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: totalOutstanding > 0
                      ? () => context.push('/customers/$customerId/pay')
                      : null,
                  icon: const Icon(Icons.payments_outlined),
                  label: const Text('Collect Payment'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Orders',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          ordersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (Object err, _) => Text(err.toString()),
            data: (List<CustomerOrder> list) {
              if (list.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No orders recorded yet.'),
                  ),
                );
              }
              return Column(
                children: list
                    .map(
                      (CustomerOrder order) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            onTap: () => context.push('/orders/${order.id}'),
                            title: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Text(
                                  order.orderNumber,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                StatusBadge(status: order.status),
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'Bill: ${CurrencyFormatter.formatPaise(order.totalPaise)} • Due: ${CurrencyFormatter.formatPaise(order.outstandingPaise)}\n${DateFormatter.formatDate(order.orderDate)}',
                              ),
                            ),
                            isThreeLine: true,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Payments Received',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          paymentsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (Object err, _) => Text(err.toString()),
            data: (List<CustomerPayment> payments) {
              if (payments.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No payments recorded yet.'),
                  ),
                );
              }
              return Column(
                children: payments
                    .map(
                      (CustomerPayment pay) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: financeColors.receivedContainer,
                              child: Icon(
                                Icons.south_west_rounded,
                                color: financeColors.received,
                              ),
                            ),
                            title: Text(
                              CurrencyFormatter.formatPaise(pay.amountPaise),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${DateFormatter.formatDateTime(pay.receivedAt)} • ${pay.paymentMethod.label}',
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
