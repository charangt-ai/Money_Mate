/// Supported payment methods for MoneyMate transactions.
enum PaymentMethod {
  cash('cash', 'Cash'),
  upi('upi', 'UPI'),
  bankTransfer('bank_transfer', 'Bank Transfer'),
  other('other', 'Other');

  const PaymentMethod(this.value, this.label);

  final String value;
  final String label;

  static PaymentMethod fromValue(String? raw) {
    return PaymentMethod.values.firstWhere(
      (PaymentMethod m) => m.value == raw,
      orElse: () => PaymentMethod.cash,
    );
  }
}

/// Settlement status for lending, borrowing, and customer orders.
enum RecordStatus {
  unpaid('unpaid', 'Unpaid'),
  partiallyPaid('partially_paid', 'Partially Paid'),
  settled('settled', 'Settled');

  const RecordStatus(this.value, this.label);

  final String value;
  final String label;

  static RecordStatus fromValue(String? raw) {
    return RecordStatus.values.firstWhere(
      (RecordStatus s) => s.value == raw,
      orElse: () => RecordStatus.unpaid,
    );
  }

  /// Derives status purely from principal and total repaid/allocated paise.
  static RecordStatus fromAmounts({
    required int principalPaise,
    required int paidPaise,
  }) {
    if (paidPaise <= 0) return RecordStatus.unpaid;
    if (paidPaise >= principalPaise) return RecordStatus.settled;
    return RecordStatus.partiallyPaid;
  }
}
