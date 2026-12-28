import '../constants/finance_enums.dart';
import '../errors/app_exception.dart';

/// Pure financial calculation and validation rules using integer paise.
class FinanceRules {
  FinanceRules._();

  /// Computes remaining outstanding balance (`principal - repaid`), clamped at 0.
  static int calculateOutstandingPaise({
    required int principalPaise,
    required int repaidPaise,
  }) {
    final int remaining = principalPaise - repaidPaise;
    return remaining < 0 ? 0 : remaining;
  }

  /// Validates that a new principal amount (lending/borrowing/expense) is > 0.
  static void validatePositiveAmount(
    int amountPaise, {
    String label = 'Amount',
  }) {
    if (amountPaise <= 0) {
      throw ValidationException('$label must be greater than zero.');
    }
  }

  /// Validates that a repayment is > 0 and does not exceed [outstandingPaise].
  static void validateRepayment({
    required int repaymentPaise,
    required int outstandingPaise,
  }) {
    if (repaymentPaise <= 0) {
      throw const ValidationException(
        'Repayment amount must be greater than zero.',
      );
    }
    if (outstandingPaise <= 0) {
      throw const ValidationException('This record is already settled.');
    }
    if (repaymentPaise > outstandingPaise) {
      throw const ValidationException(
        'Repayment cannot exceed the remaining outstanding amount.',
      );
    }
  }

  /// Splits [repaymentPaise] into the portion applied to [outstandingPaise]
  /// and any excess overpayment that flips the balance direction.
  static RepaymentSplit splitRepaymentWithExcess({
    required int repaymentPaise,
    required int outstandingPaise,
  }) {
    if (repaymentPaise <= 0) {
      throw const ValidationException(
        'Repayment amount must be greater than zero.',
      );
    }
    if (outstandingPaise <= 0) {
      throw const ValidationException('This record is already settled.');
    }
    final int applied = repaymentPaise <= outstandingPaise
        ? repaymentPaise
        : outstandingPaise;
    final int excess = repaymentPaise - applied;
    return RepaymentSplit(appliedPaise: applied, excessPaise: excess);
  }

  /// Derives settlement status from principal and repaid amounts.
  static RecordStatus deriveStatus({
    required int principalPaise,
    required int repaidPaise,
  }) {
    return RecordStatus.fromAmounts(
      principalPaise: principalPaise,
      paidPaise: repaidPaise,
    );
  }

  /// Computes `Previous Customer Outstanding + Current Order Total - Payment Received`.
  static int calculateNewCustomerOutstandingPaise({
    required int previousOutstandingPaise,
    required int orderTotalPaise,
    required int paymentReceivedPaise,
  }) {
    final int result =
        previousOutstandingPaise + orderTotalPaise - paymentReceivedPaise;
    return result < 0 ? 0 : result;
  }

  /// Allocates [paymentPaise] across [unpaidOrders] using FIFO (oldest first).
  ///
  /// Throws [ValidationException] if [paymentPaise] <= 0 or exceeds total due.
  static List<OrderAllocationResult> allocatePaymentFifo({
    required int paymentPaise,
    required List<OrderBalanceInput> unpaidOrders,
  }) {
    if (paymentPaise <= 0) {
      throw const ValidationException(
        'Payment amount must be greater than zero.',
      );
    }

    final List<OrderBalanceInput> sorted =
        List<OrderBalanceInput>.from(
          unpaidOrders.where((OrderBalanceInput o) => o.outstandingPaise > 0),
        )..sort(
          (OrderBalanceInput a, OrderBalanceInput b) =>
              a.orderDate.compareTo(b.orderDate),
        );

    final int totalDue = sorted.fold<int>(
      0,
      (int sum, OrderBalanceInput o) => sum + o.outstandingPaise,
    );
    if (paymentPaise > totalDue) {
      throw const ValidationException(
        'Payment amount cannot exceed total customer outstanding.',
      );
    }

    int remainingPayment = paymentPaise;
    final List<OrderAllocationResult> allocations = <OrderAllocationResult>[];

    for (final OrderBalanceInput order in sorted) {
      if (remainingPayment <= 0) break;
      final int allocate = remainingPayment < order.outstandingPaise
          ? remainingPayment
          : order.outstandingPaise;
      if (allocate > 0) {
        allocations.add(
          OrderAllocationResult(orderId: order.orderId, amountPaise: allocate),
        );
        remainingPayment -= allocate;
      }
    }

    return allocations;
  }

  /// Validates manual order allocations against [paymentPaise] and each order's due.
  static void validateManualAllocations({
    required int paymentPaise,
    required Map<String, int> allocationsByOrderId,
    required Map<String, int> outstandingByOrderId,
  }) {
    if (paymentPaise <= 0) {
      throw const ValidationException(
        'Payment amount must be greater than zero.',
      );
    }

    int totalAllocated = 0;
    for (final MapEntry<String, int> entry in allocationsByOrderId.entries) {
      final int amount = entry.value;
      if (amount <= 0) {
        throw const ValidationException(
          'Each allocated amount must be greater than zero.',
        );
      }
      final int orderDue = outstandingByOrderId[entry.key] ?? 0;
      if (amount > orderDue) {
        throw const ValidationException(
          'Allocation cannot exceed an order\'s outstanding amount.',
        );
      }
      totalAllocated += amount;
    }

    if (totalAllocated <= 0) {
      throw const ValidationException(
        'Allocate the payment to at least one order.',
      );
    }
    if (totalAllocated > paymentPaise) {
      throw const ValidationException(
        'Total allocated amount cannot exceed the payment amount.',
      );
    }
  }

  /// Checks whether [a] and [b] fall on the same local calendar date.
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Checks whether [date] falls in [year]-[month].
  static bool isInMonth(DateTime date, int year, int month) {
    return date.year == year && date.month == month;
  }
}

class OrderBalanceInput {
  const OrderBalanceInput({
    required this.orderId,
    required this.orderDate,
    required this.outstandingPaise,
  });

  final String orderId;
  final DateTime orderDate;
  final int outstandingPaise;
}

class OrderAllocationResult {
  const OrderAllocationResult({
    required this.orderId,
    required this.amountPaise,
  });

  final String orderId;
  final int amountPaise;
}

class RepaymentSplit {
  const RepaymentSplit({
    required this.appliedPaise,
    required this.excessPaise,
  });

  final int appliedPaise;
  final int excessPaise;

  bool get hasExcess => excessPaise > 0;
}
