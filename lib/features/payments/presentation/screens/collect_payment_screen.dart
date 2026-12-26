import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/constants/finance_enums.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/finance_rules.dart';
import '../../../../core/utils/validators.dart';
import '../../../contacts/domain/entities/contact.dart';
import '../../../contacts/presentation/providers/contacts_providers.dart';
import '../../../orders/domain/entities/customer_order.dart';
import '../../../orders/presentation/providers/orders_providers.dart';
import '../providers/payments_providers.dart';

class CollectPaymentScreen extends ConsumerStatefulWidget {
  const CollectPaymentScreen({super.key, required this.customerId});

  final String customerId;

  @override
  ConsumerState<CollectPaymentScreen> createState() =>
      _CollectPaymentScreenState();
}

class _CollectPaymentScreenState extends ConsumerState<CollectPaymentScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  PaymentMethod _paymentMethod = PaymentMethod.upi;
  final DateTime _receivedAt = DateTime.now();
  bool _useFifo = true;
  String? _selectedOrderId;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit(
    Contact? customer,
    List<CustomerOrder> unpaidOrders,
    int totalOutstanding,
  ) async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final int? amountPaise = CurrencyFormatter.parseRupeesToPaise(
      _amountController.text,
    );
    if (amountPaise == null || amountPaise <= 0) return;

    if (amountPaise > totalOutstanding) {
      setState(() {
        _error =
            'Payment cannot exceed total due ${CurrencyFormatter.formatPaise(totalOutstanding)}.';
      });
      return;
    }

    Map<String, int>? manualAllocations;
    if (!_useFifo) {
      if (_selectedOrderId == null) {
        setState(() => _error = 'Please select an order to allocate to.');
        return;
      }
      final CustomerOrder selected = unpaidOrders.firstWhere(
        (CustomerOrder o) => o.id == _selectedOrderId,
      );
      if (amountPaise > selected.outstandingPaise) {
        setState(() {
          _error =
              'Amount exceeds selected order due (${CurrencyFormatter.formatPaise(selected.outstandingPaise)}). Use FIFO to split across orders.';
        });
        return;
      }
      manualAllocations = <String, int>{selected.id: amountPaise};
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref
          .read(paymentsRepositoryProvider)
          .collectCustomerPayment(
            customerId: widget.customerId,
            customerName: customer?.name ?? 'Customer',
            amountPaise: amountPaise,
            receivedAt: _receivedAt,
            paymentMethod: _paymentMethod,
            referenceNumber: _referenceController.text,
            note: _noteController.text,
            manualAllocationsByOrderId: manualAllocations,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Customer payment collected.')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Contact> contacts =
        ref.watch(contactsStreamProvider).value ?? const <Contact>[];
    final Contact? customer = contacts
        .where((Contact c) => c.id == widget.customerId)
        .firstOrNull;
    final List<CustomerOrder> allOrders =
        ref.watch(customerOrdersStreamProvider(widget.customerId)).value ??
        const <CustomerOrder>[];

    final List<CustomerOrder> unpaidOrders =
        allOrders
            .where((CustomerOrder o) => o.outstandingPaise > 0)
            .toList(growable: false)
          ..sort(
            (CustomerOrder a, CustomerOrder b) =>
                a.orderDate.compareTo(b.orderDate),
          );

    final int totalOutstanding = unpaidOrders.fold<int>(
      0,
      (int sum, CustomerOrder o) => sum + o.outstandingPaise,
    );

    final int enteredPaise =
        CurrencyFormatter.parseRupeesToPaise(_amountController.text) ?? 0;

    List<OrderAllocationResult> fifoPreview = const <OrderAllocationResult>[];
    if (_useFifo && enteredPaise > 0 && enteredPaise <= totalOutstanding) {
      fifoPreview = FinanceRules.allocatePaymentFifo(
        paymentPaise: enteredPaise,
        unpaidOrders: unpaidOrders
            .map(
              (CustomerOrder o) => OrderBalanceInput(
                orderId: o.id,
                orderDate: o.orderDate,
                outstandingPaise: o.outstandingPaise,
              ),
            )
            .toList(),
      );
    }

    final FinanceColors financeColors =
        Theme.of(context).extension<FinanceColors>() ?? FinanceColors.light;

    return Scaffold(
      appBar: AppBar(title: Text('Collect Payment • ${customer?.name ?? ''}')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: financeColors.pendingContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Total Customer Due',
                    style: TextStyle(
                      color: financeColors.pending,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    CurrencyFormatter.formatPaise(totalOutstanding),
                    style: TextStyle(
                      color: financeColors.pending,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _error!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Amount Received (₹)',
                prefixIcon: Icon(Icons.currency_rupee_rounded),
              ),
              validator: Validators.positiveAmount,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PaymentMethod>(
              initialValue: _paymentMethod,
              decoration: const InputDecoration(
                labelText: 'Payment Method',
                prefixIcon: Icon(Icons.account_balance_wallet_outlined),
              ),
              items: PaymentMethod.values
                  .map(
                    (PaymentMethod m) => DropdownMenuItem<PaymentMethod>(
                      value: m,
                      child: Text(m.label),
                    ),
                  )
                  .toList(),
              onChanged: (PaymentMethod? v) {
                if (v != null) setState(() => _paymentMethod = v);
              },
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Auto-allocate oldest orders first (FIFO)'),
              subtitle: const Text('Turn off to allocate to a specific order'),
              value: _useFifo,
              onChanged: (bool val) {
                setState(() {
                  _useFifo = val;
                  if (!val && unpaidOrders.isNotEmpty) {
                    _selectedOrderId ??= unpaidOrders.first.id;
                  }
                });
              },
            ),
            if (!_useFifo && unpaidOrders.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedOrderId,
                decoration: const InputDecoration(labelText: 'Select Order'),
                items: unpaidOrders
                    .map(
                      (CustomerOrder o) => DropdownMenuItem<String>(
                        value: o.id,
                        child: Text(
                          '${o.orderNumber} (Due ${CurrencyFormatter.formatPaise(o.outstandingPaise)})',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (String? id) =>
                    setState(() => _selectedOrderId = id),
              ),
            ],
            if (_useFifo && fifoPreview.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'FIFO Allocation Preview',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      ...fifoPreview.map((OrderAllocationResult alloc) {
                        final CustomerOrder ord = unpaidOrders.firstWhere(
                          (CustomerOrder o) => o.id == alloc.orderId,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Text(
                                '${ord.orderNumber} (${DateFormatter.formatDate(ord.orderDate)})',
                              ),
                              Text(
                                CurrencyFormatter.formatPaise(
                                  alloc.amountPaise,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _referenceController,
              decoration: const InputDecoration(
                labelText: 'Reference Number (optional)',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _noteController,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving || totalOutstanding <= 0
                  ? null
                  : () => _submit(customer, unpaidOrders, totalOutstanding),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save Payment'),
            ),
          ],
        ),
      ),
    );
  }
}
