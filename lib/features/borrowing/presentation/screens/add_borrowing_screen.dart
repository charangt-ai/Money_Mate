import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/finance_enums.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../../contacts/domain/entities/contact.dart';
import '../../../contacts/presentation/providers/contacts_providers.dart';
import '../../../contacts/presentation/widgets/contact_picker_dialog.dart';
import '../providers/borrowing_providers.dart';

class AddBorrowingScreen extends ConsumerStatefulWidget {
  const AddBorrowingScreen({super.key});

  @override
  ConsumerState<AddBorrowingScreen> createState() => _AddBorrowingScreenState();
}

class _AddBorrowingScreenState extends ConsumerState<AddBorrowingScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  Contact? _selectedContact;
  DateTime _date = DateTime.now();
  DateTime? _expectedRepaymentDate;
  PaymentMethod _paymentMethod = PaymentMethod.upi;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isExpected}) async {
    final DateTime initial = isExpected
        ? (_expectedRepaymentDate ?? _date)
        : _date;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isExpected) {
        _expectedRepaymentDate = picked;
      } else {
        _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
        );
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    if (_selectedContact == null) {
      setState(() => _error = 'Please select or add a lender.');
      return;
    }

    final int? amountPaise = CurrencyFormatter.parseRupeesToPaise(
      _amountController.text,
    );
    if (amountPaise == null || amountPaise <= 0) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref
          .read(borrowingRepositoryProvider)
          .createBorrowing(
            contactId: _selectedContact!.id,
            contactName: _selectedContact!.name,
            principalAmountPaise: amountPaise,
            date: _date,
            paymentMethod: _paymentMethod,
            expectedRepaymentDate: _expectedRepaymentDate,
            note: _noteController.text,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Money borrowed recorded.')),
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

    return Scaffold(
      appBar: AppBar(title: const Text('Borrow Money')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            if (_error != null) ...<Widget>[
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
              const SizedBox(height: 16),
            ],
            Row(
              children: <Widget>[
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedContact?.id,
                    decoration: const InputDecoration(
                      labelText: 'Lender / Contact',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    items: contacts
                        .map(
                          (Contact c) => DropdownMenuItem<String>(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        )
                        .toList(),
                    onChanged: (String? id) {
                      if (id == null) return;
                      setState(() {
                        _selectedContact = contacts.firstWhere(
                          (Contact c) => c.id == id,
                        );
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Add new contact',
                  onPressed: () async {
                    final Contact? created = await showAddContactDialog(
                      context,
                      ref,
                      defaultRoles: const <String>['friend'],
                    );
                    if (created != null && mounted) {
                      setState(() => _selectedContact = created);
                    }
                  },
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount Borrowed (₹)',
                prefixIcon: Icon(Icons.currency_rupee_rounded),
              ),
              validator: Validators.positiveAmount,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<PaymentMethod>(
              initialValue: _paymentMethod,
              decoration: const InputDecoration(
                labelText: 'Payment Method Received',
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
              onChanged: (PaymentMethod? value) {
                if (value != null) setState(() => _paymentMethod = value);
              },
            ),
            const SizedBox(height: 16),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              tileColor: Colors.white,
              leading: const Icon(Icons.calendar_today_outlined),
              title: const Text('Date'),
              subtitle: Text(DateFormatter.formatDate(_date)),
              onTap: () => _pickDate(isExpected: false),
            ),
            const SizedBox(height: 12),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              tileColor: Colors.white,
              leading: const Icon(Icons.event_outlined),
              title: const Text('Expected Repayment Date (optional)'),
              subtitle: Text(
                _expectedRepaymentDate != null
                    ? DateFormatter.formatDate(_expectedRepaymentDate!)
                    : 'Not set',
              ),
              trailing: _expectedRepaymentDate != null
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () =>
                          setState(() => _expectedRepaymentDate = null),
                    )
                  : null,
              onTap: () => _pickDate(isExpected: true),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _noteController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                prefixIcon: Icon(Icons.notes_outlined),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save Borrowed Amount'),
            ),
          ],
        ),
      ),
    );
  }
}
