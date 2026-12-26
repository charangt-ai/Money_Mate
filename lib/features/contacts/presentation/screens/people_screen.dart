import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../borrowing/domain/entities/borrowing_record.dart';
import '../../../borrowing/presentation/providers/borrowing_providers.dart';
import '../../../lending/domain/entities/lending_record.dart';
import '../../../lending/presentation/providers/lending_providers.dart';
import '../../../orders/domain/entities/customer_order.dart';
import '../../../orders/presentation/providers/orders_providers.dart';
import '../../domain/entities/contact.dart';
import '../providers/contacts_providers.dart';

/// People hub with tabs for Customers, Money Given, and Money Borrowed.
class PeopleScreen extends StatefulWidget {
  const PeopleScreen({super.key});

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int currentTab = _tabController.index;

    return Scaffold(
      appBar: AppBar(
        title: const Text('People'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const <Tab>[
            Tab(text: 'Customers'),
            Tab(text: 'Money Given'),
            Tab(text: 'Borrowed'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const <Widget>[
          _CustomersListTab(),
          _LendingListTab(),
          _BorrowingListTab(),
        ],
      ),
      floatingActionButton: currentTab == 0
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/customers/add'),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Add Customer'),
            )
          : currentTab == 1
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/lending/add'),
              icon: const Icon(Icons.add),
              label: const Text('Give Money'),
            )
          : FloatingActionButton.extended(
              onPressed: () => context.push('/borrowing/add'),
              icon: const Icon(Icons.add),
              label: const Text('Borrow Money'),
            ),
    );
  }
}

class _CustomersListTab extends ConsumerStatefulWidget {
  const _CustomersListTab();

  @override
  ConsumerState<_CustomersListTab> createState() => _CustomersListTabState();
}

class _CustomersListTabState extends ConsumerState<_CustomersListTab> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<Contact>> contactsAsync = ref.watch(
      contactsStreamProvider,
    );
    final List<CustomerOrder> allOrders =
        ref.watch(allOrdersStreamProvider).value ?? const <CustomerOrder>[];
    final FinanceColors financeColors =
        Theme.of(context).extension<FinanceColors>() ?? FinanceColors.light;

    final Map<String, int> dueByCustomer = <String, int>{};
    for (final CustomerOrder order in allOrders) {
      dueByCustomer[order.customerId] =
          (dueByCustomer[order.customerId] ?? 0) + order.outstandingPaise;
    }

    return contactsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object err, _) => Center(child: Text(err.toString())),
      data: (List<Contact> contacts) {
        final List<Contact> customers = contacts
            .where((Contact c) => c.hasRole('customer'))
            .where(
              (Contact c) =>
                  _searchQuery.isEmpty ||
                  c.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                  c.phone.contains(_searchQuery),
            )
            .toList(growable: false);

        final int totalCustomerDue = dueByCustomer.values.fold<int>(
          0,
          (int sum, int due) => sum + due,
        );

        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                onChanged: (String v) =>
                    setState(() => _searchQuery = v.trim()),
                decoration: const InputDecoration(
                  hintText: 'Search customers by name or phone',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: customers.isEmpty
                  ? const _EmptyListState(
                      icon: Icons.storefront_outlined,
                      title: 'No customers yet',
                      subtitle:
                          'Tap "Add Customer" to create a customer and track orders and dues.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                      itemCount: customers.length + 1,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (BuildContext context, int index) {
                        if (index == 0) {
                          return _TotalBanner(
                            label: 'Total Customer Outstanding',
                            amountPaise: totalCustomerDue,
                            color: financeColors.pending,
                            containerColor: financeColors.pendingContainer,
                          );
                        }
                        final Contact customer = customers[index - 1];
                        final int due = dueByCustomer[customer.id] ?? 0;

                        return Card(
                          child: ListTile(
                            onTap: () =>
                                context.push('/customers/${customer.id}'),
                            title: Text(
                              customer.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: customer.phone.isNotEmpty
                                ? Text(customer.phone)
                                : null,
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: <Widget>[
                                Text(
                                  CurrencyFormatter.formatPaise(due),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: due > 0
                                        ? financeColors.pending
                                        : financeColors.received,
                                  ),
                                ),
                                Text(
                                  due > 0 ? 'Due' : 'Settled',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _LendingListTab extends ConsumerWidget {
  const _LendingListTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<LendingRecord>> lendingsAsync = ref.watch(
      lendingsStreamProvider,
    );
    final FinanceColors financeColors =
        Theme.of(context).extension<FinanceColors>() ?? FinanceColors.light;

    return lendingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object err, _) => Center(child: Text(err.toString())),
      data: (List<LendingRecord> lendings) {
        if (lendings.isEmpty) {
          return const _EmptyListState(
            icon: Icons.arrow_upward_rounded,
            title: 'No money given yet',
            subtitle: 'Tap "Give Money" to record money lent to a friend.',
          );
        }

        final int totalReceivable = lendings.fold<int>(
          0,
          (int sum, LendingRecord item) => sum + item.remainingPaise,
        );

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          itemCount: lendings.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (BuildContext context, int index) {
            if (index == 0) {
              return _TotalBanner(
                label: 'Total Lending Receivable',
                amountPaise: totalReceivable,
                color: financeColors.received,
                containerColor: financeColors.receivedContainer,
              );
            }

            final LendingRecord record = lendings[index - 1];
            return Card(
              child: ListTile(
                onTap: () => context.push('/lending/${record.id}'),
                title: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        record.contactName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    StatusBadge(status: record.status),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Given: ${CurrencyFormatter.formatPaise(record.principalAmountPaise)} • Remaining: ${CurrencyFormatter.formatPaise(record.remainingPaise)}',
                      ),
                      Text(
                        '${DateFormatter.formatDate(record.date)} • ${record.paymentMethod.label}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _BorrowingListTab extends ConsumerWidget {
  const _BorrowingListTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<BorrowingRecord>> borrowingsAsync = ref.watch(
      borrowingsStreamProvider,
    );
    final FinanceColors financeColors =
        Theme.of(context).extension<FinanceColors>() ?? FinanceColors.light;

    return borrowingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object err, _) => Center(child: Text(err.toString())),
      data: (List<BorrowingRecord> borrowings) {
        if (borrowings.isEmpty) {
          return const _EmptyListState(
            icon: Icons.arrow_downward_rounded,
            title: 'No borrowed money yet',
            subtitle: 'Tap "Borrow Money" to record money borrowed.',
          );
        }

        final int totalPayable = borrowings.fold<int>(
          0,
          (int sum, BorrowingRecord item) => sum + item.remainingPaise,
        );

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          itemCount: borrowings.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (BuildContext context, int index) {
            if (index == 0) {
              return _TotalBanner(
                label: 'Total Borrowing Payable',
                amountPaise: totalPayable,
                color: financeColors.paidOrPayable,
                containerColor: financeColors.paidOrPayableContainer,
              );
            }

            final BorrowingRecord record = borrowings[index - 1];
            return Card(
              child: ListTile(
                onTap: () => context.push('/borrowing/${record.id}'),
                title: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        record.contactName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    StatusBadge(status: record.status),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Borrowed: ${CurrencyFormatter.formatPaise(record.principalAmountPaise)} • Remaining: ${CurrencyFormatter.formatPaise(record.remainingPaise)}',
                      ),
                      Text(
                        '${DateFormatter.formatDate(record.date)} • ${record.paymentMethod.label}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _TotalBanner extends StatelessWidget {
  const _TotalBanner({
    required this.label,
    required this.amountPaise,
    required this.color,
    required this.containerColor,
  });

  final String label;
  final int amountPaise;
  final Color color;
  final Color containerColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: containerColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            label,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            CurrencyFormatter.formatPaise(amountPaise),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyListState extends StatelessWidget {
  const _EmptyListState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 48, color: colors.primary),
            const SizedBox(height: 12),
            Text(
              title,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
