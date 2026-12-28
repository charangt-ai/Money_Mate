import 'package:flutter_test/flutter_test.dart';
import 'package:money_mate/core/constants/finance_enums.dart';
import 'package:money_mate/core/errors/app_exception.dart';
import 'package:money_mate/core/utils/finance_rules.dart';

void main() {
  group('FinanceRules', () {
    test('lending ₹10,000 - ₹5,000 repaid = ₹5,000 receivable', () {
      final int outstanding = FinanceRules.calculateOutstandingPaise(
        principalPaise: 1000000,
        repaidPaise: 500000,
      );
      expect(outstanding, 500000);
      expect(
        FinanceRules.deriveStatus(principalPaise: 1000000, repaidPaise: 500000),
        RecordStatus.partiallyPaid,
      );
    });

    test('borrowing ₹15,000 - ₹5,000 repaid = ₹10,000 payable', () {
      final int outstanding = FinanceRules.calculateOutstandingPaise(
        principalPaise: 1500000,
        repaidPaise: 500000,
      );
      expect(outstanding, 1000000);
    });

    test('full repayment marks record settled and outstanding 0', () {
      expect(
        FinanceRules.calculateOutstandingPaise(
          principalPaise: 1000000,
          repaidPaise: 1000000,
        ),
        0,
      );
      expect(
        FinanceRules.deriveStatus(
          principalPaise: 1000000,
          repaidPaise: 1000000,
        ),
        RecordStatus.settled,
      );
    });

    test('rejects repayment greater than outstanding or <= 0', () {
      expect(
        () => FinanceRules.validateRepayment(
          repaymentPaise: 600000,
          outstandingPaise: 500000,
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => FinanceRules.validateRepayment(
          repaymentPaise: 0,
          outstandingPaise: 500000,
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('₹10,000 order - ₹5,000 payment = ₹5,000 order due', () {
      final int due = FinanceRules.calculateOutstandingPaise(
        principalPaise: 1000000,
        repaidPaise: 500000,
      );
      expect(due, 500000);
    });

    test(
      'previous due ₹5,000 + new order ₹3,000 - ₹0 = ₹8,000 customer due',
      () {
        final int newDue = FinanceRules.calculateNewCustomerOutstandingPaise(
          previousOutstandingPaise: 500000,
          orderTotalPaise: 300000,
          paymentReceivedPaise: 0,
        );
        expect(newDue, 800000);
      },
    );

    test(
      'FIFO allocates ₹5,000 to oldest order (₹5,000) leaving ₹3,000 on 2nd',
      () {
        final List<OrderAllocationResult> allocations =
            FinanceRules.allocatePaymentFifo(
              paymentPaise: 500000,
              unpaidOrders: <OrderBalanceInput>[
                OrderBalanceInput(
                  orderId: 'ord-2',
                  orderDate: DateTime(2026, 12, 2),
                  outstandingPaise: 300000,
                ),
                OrderBalanceInput(
                  orderId: 'ord-1',
                  orderDate: DateTime(2026, 12, 1),
                  outstandingPaise: 500000,
                ),
              ],
            );

        expect(allocations.length, 1);
        expect(allocations.first.orderId, 'ord-1');
        expect(allocations.first.amountPaise, 500000);
      },
    );

    test('FIFO splits ₹6,500 across ₹5,000 and ₹3,000 orders', () {
      final List<OrderAllocationResult> allocations =
          FinanceRules.allocatePaymentFifo(
            paymentPaise: 650000,
            unpaidOrders: <OrderBalanceInput>[
              OrderBalanceInput(
                orderId: 'ord-1',
                orderDate: DateTime(2026, 12, 1),
                outstandingPaise: 500000,
              ),
              OrderBalanceInput(
                orderId: 'ord-2',
                orderDate: DateTime(2026, 12, 2),
                outstandingPaise: 300000,
              ),
            ],
          );

      expect(allocations.length, 2);
      expect(allocations[0].orderId, 'ord-1');
      expect(allocations[0].amountPaise, 500000);
      expect(allocations[1].orderId, 'ord-2');
      expect(allocations[1].amountPaise, 150000);
    });

    test('FIFO rejects payment exceeding total customer outstanding', () {
      expect(
        () => FinanceRules.allocatePaymentFifo(
          paymentPaise: 900000,
          unpaidOrders: <OrderBalanceInput>[
            OrderBalanceInput(
              orderId: 'ord-1',
              orderDate: DateTime(2026, 12, 1),
              outstandingPaise: 500000,
            ),
            OrderBalanceInput(
              orderId: 'ord-2',
              orderDate: DateTime(2026, 12, 2),
              outstandingPaise: 300000,
            ),
          ],
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('₹10,000 order - ₹5,000 payment = ₹5,000 order due', () {
      final int due = FinanceRules.calculateOutstandingPaise(
        principalPaise: 1000000,
        repaidPaise: 500000,
      );
      expect(due, 500000);
    });

    test(
      'previous due ₹5,000 + new order ₹3,000 - ₹0 = ₹8,000 customer due',
      () {
        final int newDue = FinanceRules.calculateNewCustomerOutstandingPaise(
          previousOutstandingPaise: 500000,
          orderTotalPaise: 300000,
          paymentReceivedPaise: 0,
        );
        expect(newDue, 800000);
      },
    );

    test(
      'FIFO allocates ₹5,000 to oldest order (₹5,000) leaving ₹3,000 on 2nd',
      () {
        final List<OrderAllocationResult> allocations =
            FinanceRules.allocatePaymentFifo(
              paymentPaise: 500000,
              unpaidOrders: <OrderBalanceInput>[
                OrderBalanceInput(
                  orderId: 'ord-2',
                  orderDate: DateTime(2026, 12, 2),
                  outstandingPaise: 300000,
                ),
                OrderBalanceInput(
                  orderId: 'ord-1',
                  orderDate: DateTime(2026, 12, 1),
                  outstandingPaise: 500000,
                ),
              ],
            );

        expect(allocations.length, 1);
        expect(allocations.first.orderId, 'ord-1');
        expect(allocations.first.amountPaise, 500000);
      },
    );

    test('FIFO splits ₹6,500 across ₹5,000 and ₹3,000 orders', () {
      final List<OrderAllocationResult> allocations =
          FinanceRules.allocatePaymentFifo(
            paymentPaise: 650000,
            unpaidOrders: <OrderBalanceInput>[
              OrderBalanceInput(
                orderId: 'ord-1',
                orderDate: DateTime(2026, 12, 1),
                outstandingPaise: 500000,
              ),
              OrderBalanceInput(
                orderId: 'ord-2',
                orderDate: DateTime(2026, 12, 2),
                outstandingPaise: 300000,
              ),
            ],
          );

      expect(allocations.length, 2);
      expect(allocations[0].orderId, 'ord-1');
      expect(allocations[0].amountPaise, 500000);
      expect(allocations[1].orderId, 'ord-2');
      expect(allocations[1].amountPaise, 150000);
    });

    test('FIFO rejects payment exceeding total customer outstanding', () {
      expect(
        () => FinanceRules.allocatePaymentFifo(
          paymentPaise: 900000,
          unpaidOrders: <OrderBalanceInput>[
            OrderBalanceInput(
              orderId: 'ord-1',
              orderDate: DateTime(2026, 12, 1),
              outstandingPaise: 500000,
            ),
            OrderBalanceInput(
              orderId: 'ord-2',
              orderDate: DateTime(2026, 12, 2),
              outstandingPaise: 300000,
            ),
          ],
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('isSameDay and isInMonth filter dates accurately', () {
      final DateTime d1 = DateTime(2026, 12, 26, 9, 30);
      final DateTime d2 = DateTime(2026, 12, 26, 22, 15);
      final DateTime d3 = DateTime(2026, 12, 25, 23, 59);
      expect(FinanceRules.isSameDay(d1, d2), isTrue);
      expect(FinanceRules.isSameDay(d1, d3), isFalse);
      expect(FinanceRules.isInMonth(d3, 2026, 12), isTrue);
      expect(FinanceRules.isInMonth(d3, 2026, 11), isFalse);
    });

    test(
      'splitRepaymentWithExcess splits ₹10,000 paid on ₹5,000 remaining into ₹5,000 applied + ₹5,000 excess',
      () {
        final RepaymentSplit overpay = FinanceRules.splitRepaymentWithExcess(
          repaymentPaise: 1000000,
          outstandingPaise: 500000,
        );
        expect(overpay.appliedPaise, 500000);
        expect(overpay.excessPaise, 500000);
        expect(overpay.hasExcess, isTrue);

        final RepaymentSplit partial = FinanceRules.splitRepaymentWithExcess(
          repaymentPaise: 300000,
          outstandingPaise: 500000,
        );
        expect(partial.appliedPaise, 300000);
        expect(partial.excessPaise, 0);
        expect(partial.hasExcess, isFalse);

        expect(
          () => FinanceRules.splitRepaymentWithExcess(
            repaymentPaise: 0,
            outstandingPaise: 500000,
          ),
          throwsA(isA<ValidationException>()),
        );
        expect(
          () => FinanceRules.splitRepaymentWithExcess(
            repaymentPaise: 100000,
            outstandingPaise: 0,
          ),
          throwsA(isA<ValidationException>()),
        );
      },
    );
  });
}
