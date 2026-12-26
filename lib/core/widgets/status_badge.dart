import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../constants/finance_enums.dart';

/// Displays a [RecordStatus] with both text and semantic color.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final RecordStatus status;

  @override
  Widget build(BuildContext context) {
    final FinanceColors financeColors =
        Theme.of(context).extension<FinanceColors>() ?? FinanceColors.light;

    final (Color fg, Color bg) = switch (status) {
      RecordStatus.settled => (
        financeColors.received,
        financeColors.receivedContainer,
      ),
      RecordStatus.partiallyPaid => (
        financeColors.pending,
        financeColors.pendingContainer,
      ),
      RecordStatus.unpaid => (
        financeColors.paidOrPayable,
        financeColors.paidOrPayableContainer,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
