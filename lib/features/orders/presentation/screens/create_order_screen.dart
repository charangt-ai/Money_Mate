import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/constants/finance_enums.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/finance_rules.dart';
import '../../../contacts/domain/entities/contact.dart';
import '../../../contacts/presentation/providers/contacts_providers.dart';
import '../../domain/entities/customer_order.dart';
import '../../domain/repositories/orders_repository.dart';
import '../providers/orders_providers.dart';

class CreateOrderScreen extends ConsumerStatefulWidget {
  const CreateOrderScreen({super.key, required this.customerId});

  final String customerId;

  @override
  ConsumerState<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends ConsumerState<CreateOrderScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _simpleBillController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();
  final TextEditingController _taxController = TextEditingController();
  final TextEditingController _paymentNowController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  final List<_EditableOrderItem> _items = <_EditableOrderItem>[];
  DateTime _orderDate = DateTime.now();
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _simpleBillController.dispose();
    _discountController.dispose();
    _taxController.dispose();
    _paymentNowController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  int get _subtotalPaise {
    if (_items.isNotEmpty) {
      return _items.fold<int>(
        0,
        (int sum, _EditableOrderItem item) => sum + item.lineTotalPaise,
      );
    }
    return CurrencyFormatter.parseRupeesToPaise(_simpleBillController.text) ??
        0;
  }

  int get _discountPaise =>
      CurrencyFormatter.parseRupeesToPaise(_discountController.text) ?? 0;

  int get _taxPaise =>
      CurrencyFormatter.parseRupeesToPaise(_taxController.text) ?? 0;

  int get _orderTotalPaise {
    final int total = _subtotalPaise - _discountPaise + _taxPaise;
    return total < 0 ? 0 : total;
  }

  int get _paymentNowPaise =>
      CurrencyFormatter.parseRupeesToPaise(_paymentNowController.text) ?? 0;

  Future<void> _addItemDialog() async {
    final TextEditingController descCtrl = TextEditingController();
    final TextEditingController qtyCtrl = TextEditingController(text: '1');
    final TextEditingController priceCtrl = TextEditingController();
    final GlobalKey<FormState> itemFormKey = GlobalKey<FormState>();

    final _EditableOrderItem? added = await showDialog<_EditableOrderItem>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Add Order Item'),
          content: Form(
            key: itemFormKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextFormField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Item Name'),
                  validator: (String? v) => (v == null || v.trim().isEmpty)
                      ? 'Item name is required'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                  validator: (String? v) {
                    final int? q = int.tryParse(v?.trim() ?? '');
                    return (q == null || q <= 0) ? 'Enter valid qty' : null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: priceCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Unit Price (₹)',
                  ),
                  validator: (String? v) {
                    final int? p = CurrencyFormatter.parseRupeesToPaise(
                      v ?? '',
                    );
                    return (p == null || p <= 0) ? 'Enter valid price' : null;
                  },
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!itemFormKey.currentState!.validate()) return;
                Navigator.of(dialogContext).pop(
                  _EditableOrderItem(
                    description: descCtrl.text.trim(),
                    quantity: int.parse(qtyCtrl.text.trim()),
                    unitPricePaise: CurrencyFormatter.parseRupeesToPaise(
                      priceCtrl.text,
                    )!,
                  ),
                );
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    if (added != null && mounted) {
      setState(() {
        _items.add(added);
      });
    }
  }

  Future<void> _submit(Contact? customer) async {
    if (!_formKey.currentState!.validate() || _saving) return;
    if (_orderTotalPaise <= 0) {
      setState(() => _error = 'Order total must be greater than zero.');
      return;
    }
    if (_paymentNowPaise > _orderTotalPaise) {
      setState(() {
        _error = 'Payment received now cannot exceed the order total.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref
          .read(ordersRepositoryProvider)
          .createOrder(
            customerId: widget.customerId,
            customerName: customer?.name ?? 'Customer',
            orderDate: _orderDate,
            items: _items
                .map(
                  (_EditableOrderItem e) => NewOrderItemInput(
                    description: e.description,
                    quantity: e.quantity,
                    unitPricePaise: e.unitPricePaise,
                  ),
                )
                .toList(growable: false),
            subtotalPaise: _subtotalPaise,
            discountPaise: _discountPaise,
            taxPaise: _taxPaise,
            immediatePaymentPaise: _paymentNowPaise,
            paymentMethod: _paymentMethod,
            note: _noteController.text,
          );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Order created.')));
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
    final List<CustomerOrder> existingOrders =
        ref.watch(customerOrdersStreamProvider(widget.customerId)).value ??
        const <CustomerOrder>[];

    final int previousDuePaise = existingOrders.fold<int>(
      0,
      (int sum, CustomerOrder o) => sum + o.outstandingPaise,
    );
    final int newOutstandingPaise =
        FinanceRules.calculateNewCustomerOutstandingPaise(
          previousOutstandingPaise: previousDuePaise,
          orderTotalPaise: _orderTotalPaise,
          paymentReceivedPaise: _paymentNowPaise,
        );

    final FinanceColors financeColors =
        Theme.of(context).extension<FinanceColors>() ?? FinanceColors.light;

    return Scaffold(
      appBar: AppBar(title: Text('New Order • ${customer?.name ?? ''}')),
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
                    'Previous Customer Due',
                    style: TextStyle(
                      color: financeColors.pending,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    CurrencyFormatter.formatPaise(previousDuePaise),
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  'Order Items (optional)',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                TextButton.icon(
                  onPressed: _addItemDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Item'),
                ),
              ],
            ),
            if (_items.isEmpty)
              TextFormField(
                controller: _simpleBillController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Bill Amount (₹)',
                  prefixIcon: Icon(Icons.currency_rupee_rounded),
                ),
              )
            else
              Card(
                child: Column(
                  children: List<Widget>.generate(_items.length, (int idx) {
                    final _EditableOrderItem item = _items[idx];
                    return ListTile(
                      title: Text(item.description),
                      subtitle: Text(
                        '${item.quantity} × ${CurrencyFormatter.formatPaise(item.unitPricePaise)}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            CurrencyFormatter.formatPaise(item.lineTotalPaise),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () {
                              setState(() => _items.removeAt(idx));
                            },
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextFormField(
                    controller: _discountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Discount (₹)',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _taxController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: 'Tax (₹)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _paymentNowController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Payment Received Now (₹, optional)',
                prefixIcon: Icon(Icons.payments_outlined),
              ),
            ),
            if (_paymentNowPaise > 0) ...<Widget>[
              const SizedBox(height: 12),
              DropdownButtonFormField<PaymentMethod>(
                initialValue: _paymentMethod,
                decoration: const InputDecoration(labelText: 'Payment Method'),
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
            ],
            const SizedBox(height: 12),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              tileColor: Colors.white,
              leading: const Icon(Icons.calendar_today_outlined),
              title: const Text('Order Date'),
              subtitle: Text(DateFormatter.formatDate(_orderDate)),
              onTap: () async {
                final DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: _orderDate,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  setState(() => _orderDate = picked);
                }
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _noteController,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: <Widget>[
                    _SummaryLine(
                      label: 'Order Total',
                      value: CurrencyFormatter.formatPaise(_orderTotalPaise),
                    ),
                    const SizedBox(height: 6),
                    _SummaryLine(
                      label: 'Payment Received Now',
                      value: CurrencyFormatter.formatPaise(_paymentNowPaise),
                    ),
                    const Divider(height: 18),
                    _SummaryLine(
                      label: 'New Customer Outstanding',
                      value: CurrencyFormatter.formatPaise(newOutstandingPaise),
                      isBold: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : () => _submit(customer),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save Order'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditableOrderItem {
  const _EditableOrderItem({
    required this.description,
    required this.quantity,
    required this.unitPricePaise,
  });

  final String description;
  final int quantity;
  final int unitPricePaise;

  int get lineTotalPaise => quantity * unitPricePaise;
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  final String label;
  final String value;
  final bool isBold;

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
        Text(value, style: style?.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}
