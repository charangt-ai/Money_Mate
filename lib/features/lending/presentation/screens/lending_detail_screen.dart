import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/constants/finance_enums.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/finance_rules.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../domain/entities/lending_record.dart';
import '../providers/lending_providers.dart';

class LendingDetailScreen extends ConsumerWidget {
  const LendingDetailScreen({super.key, required this.lendingId});

  final String lendingId;

  Future<void> _showRepaymentDialog(
    BuildContext context,
    WidgetRef ref,
    LendingRecord lending,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return _RecordLendingRepaymentSheet(lending: lending, ref: ref);
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<LendingRecord?> lendingAsync = ref.watch(
      lendingDetailProvider(lendingId),
    );
    final AsyncValue<List<LendingRepayment>> repaymentsAsync = ref.watch(
      lendingRepaymentsProvider(lendingId),
    );
    final FinanceColors financeColors =
        Theme.of(context).extension<FinanceColors>() ?? FinanceColors.light;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Lending Detail')),
      body: lendingAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object err, _) => Center(child: Text(err.toString())),
        data: (LendingRecord? lending) {
          if (lending == null) {
            return const Center(child: Text('Lending record not found.'));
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
                          Expanded(
                            child: Text(
                              lending.contactName,
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          StatusBadge(status: lending.status),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _AmountRow(
                        label: 'Original Given',
                        amount: CurrencyFormatter.formatPaise(
                          lending.principalAmountPaise,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _AmountRow(
                        label: 'Repaid',
                        amount: CurrencyFormatter.formatPaise(
                          lending.repaidAmountPaise,
                        ),
                        valueColor: financeColors.received,
                      ),
                      const Divider(height: 24),
                      _AmountRow(
                        label: 'Remaining Receivable',
                        amount: CurrencyFormatter.formatPaise(
                          lending.remainingPaise,
                        ),
                        isBold: true,
                        valueColor: lending.isSettled
                            ? financeColors.received
                            : financeColors.pending,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Given on ${DateFormatter.formatDate(lending.date)} • ${lending.paymentMethod.label}',
                        style: textTheme.bodySmall,
                      ),
                      if (lending.expectedRepaymentDate != null) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          'Expected by ${DateFormatter.formatDate(lending.expectedRepaymentDate!)}',
                          style: textTheme.bodySmall,
                        ),
                      ],
                      if (lending.note.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(lending.note, style: textTheme.bodyMedium),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (!lending.isSettled)
                FilledButton.icon(
                  onPressed: () => _showRepaymentDialog(context, ref, lending),
                  icon: const Icon(Icons.payments_outlined),
                  label: const Text('Record Repayment'),
                ),
              const SizedBox(height: 24),
              Text(
                'Repayment History',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              repaymentsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (Object err, _) => Text(err.toString()),
                data: (List<LendingRepayment> repayments) {
                  if (repayments.isEmpty) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No repayments recorded yet.'),
                      ),
                    );
                  }
                  return Column(
                    children: repayments
                        .map(
                          (LendingRepayment r) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      financeColors.receivedContainer,
                                  child: Icon(
                                    Icons.south_west_rounded,
                                    color: financeColors.received,
                                  ),
                                ),
                                title: Text(
                                  CurrencyFormatter.formatPaise(r.amountPaise),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  '${DateFormatter.formatDateTime(r.paidAt)} • ${r.paymentMethod.label}'
                                  '${r.note.isNotEmpty ? '\n${r.note}' : ''}',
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
          );
        },
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.amount,
    this.isBold = false,
    this.valueColor,
  });

  final String label;
  final String amount;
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
          amount,
          style: style?.copyWith(
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _RecordLendingRepaymentSheet extends StatefulWidget {
  const _RecordLendingRepaymentSheet({
    required this.lending,
    required this.ref,
  });

  final LendingRecord lending;
  final WidgetRef ref;

  @override
  State<_RecordLendingRepaymentSheet> createState() =>
      _RecordLendingRepaymentSheetState();
}

class _RecordLendingRepaymentSheetState
    extends State<_RecordLendingRepaymentSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  PaymentMethod _paymentMethod = PaymentMethod.upi;
  final DateTime _paidAt = DateTime.now();
  bool _saving = false;
  String? _error;

  int _enteredPaise = 0;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_onAmountChanged);
  }

  void _onAmountChanged() {
    final int parsed =
        CurrencyFormatter.parseRupeesToPaise(_amountController.text) ?? 0;
    if (parsed != _enteredPaise) {
      setState(() => _enteredPaise = parsed);
    }
  }

  @override
  void dispose() {
    _amountController.removeListener(_onAmountChanged);
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final int? amountPaise = CurrencyFormatter.parseRupeesToPaise(
      _amountController.text,
    );
    if (amountPaise == null) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final RepaymentSplit result = await widget.ref
          .read(lendingRepositoryProvider)
          .recordRepayment(
            lendingId: widget.lending.id,
            amountPaise: amountPaise,
            paidAt: _paidAt,
            paymentMethod: _paymentMethod,
            note: _noteController.text,
          );
      if (mounted) {
        Navigator.of(context).pop();
        final String message = result.hasExcess
            ? 'Settled ${CurrencyFormatter.formatPaise(result.appliedPaise)} lending. '
                  '${CurrencyFormatter.formatPaise(result.excessPaise)} recorded as payable to ${widget.lending.contactName}.'
            : 'Repayment recorded.';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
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
    final EdgeInsets viewInsets = MediaQuery.of(context).viewInsets;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 20, 16, 24 + viewInsets.bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Record Repayment',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Remaining: ${CurrencyFormatter.formatPaise(widget.lending.remainingPaise)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Repayment Amount (₹)',
                prefixIcon: Icon(Icons.currency_rupee_rounded),
              ),
              validator: Validators.positiveAmount,
            ),
            if (_enteredPaise > widget.lending.remainingPaise) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${CurrencyFormatter.formatPaise(widget.lending.remainingPaise)} will settle this lending, '
                  'and the extra ${CurrencyFormatter.formatPaise(_enteredPaise - widget.lending.remainingPaise)} '
                  'will be recorded as payable to ${widget.lending.contactName} (Borrowing).',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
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
            const SizedBox(height: 12),
            TextFormField(
              controller: _noteController,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
            const SizedBox(height: 16),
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
                  : const Text('Save Repayment'),
            ),
          ],
        ),
      ),
    );
  }
}
