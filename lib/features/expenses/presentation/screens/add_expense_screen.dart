import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/finance_enums.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../domain/entities/expense_record.dart';
import '../providers/expenses_providers.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  ExpenseCategory? _selectedCategory;
  DateTime _spentAt = DateTime.now();
  PaymentMethod _paymentMethod = PaymentMethod.upi;
  String _label = 'personal';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit(List<ExpenseCategory> activeCategories) async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final ExpenseCategory category =
        _selectedCategory ??
        (activeCategories.isNotEmpty
            ? activeCategories.first
            : ExpenseCategory.defaults.last);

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
          .read(expensesRepositoryProvider)
          .createExpense(
            amountPaise: amountPaise,
            categoryId: category.id,
            categoryName: category.name,
            spentAt: _spentAt,
            paymentMethod: _paymentMethod,
            description: _descriptionController.text,
            label: _label,
          );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Expense recorded.')));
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
    final List<ExpenseCategory> allCategories =
        ref.watch(expenseCategoriesProvider).value ?? ExpenseCategory.defaults;
    final List<ExpenseCategory> activeCategories = allCategories
        .where((ExpenseCategory c) => c.isActive)
        .toList(growable: false);

    final ExpenseCategory? currentSelection =
        _selectedCategory ??
        (activeCategories.isNotEmpty ? activeCategories.first : null);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Expense'),
        actions: <Widget>[
          TextButton(
            onPressed: () => context.push('/expenses/categories'),
            child: const Text('Categories'),
          ),
        ],
      ),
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
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount (₹)',
                prefixIcon: Icon(Icons.currency_rupee_rounded),
              ),
              validator: Validators.positiveAmount,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: currentSelection?.id,
              decoration: const InputDecoration(
                labelText: 'Category',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: activeCategories
                  .map(
                    (ExpenseCategory c) => DropdownMenuItem<String>(
                      value: c.id,
                      child: Text(c.name),
                    ),
                  )
                  .toList(),
              onChanged: (String? id) {
                if (id == null) return;
                setState(() {
                  _selectedCategory = activeCategories.firstWhere(
                    (ExpenseCategory c) => c.id == id,
                  );
                });
              },
            ),
            const SizedBox(height: 16),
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
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: const <ButtonSegment<String>>[
                ButtonSegment<String>(
                  value: 'personal',
                  label: Text('Personal'),
                  icon: Icon(Icons.person_outline),
                ),
                ButtonSegment<String>(
                  value: 'business',
                  label: Text('Business'),
                  icon: Icon(Icons.storefront_outlined),
                ),
              ],
              selected: <String>{_label},
              onSelectionChanged: (Set<String> selected) {
                setState(() => _label = selected.first);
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
              subtitle: Text(DateFormatter.formatDate(_spentAt)),
              onTap: () async {
                final DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: _spentAt,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  setState(() {
                    _spentAt = DateTime(
                      picked.year,
                      picked.month,
                      picked.day,
                      _spentAt.hour,
                      _spentAt.minute,
                    );
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                prefixIcon: Icon(Icons.notes_outlined),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : () => _submit(activeCategories),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save Expense'),
            ),
          ],
        ),
      ),
    );
  }
}
