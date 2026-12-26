import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_mate/app/app.dart';
import 'package:money_mate/core/constants/finance_enums.dart';
import 'package:money_mate/features/authentication/domain/entities/app_user.dart';
import 'package:money_mate/features/authentication/presentation/providers/auth_providers.dart';
import 'package:money_mate/features/expenses/domain/entities/expense_record.dart';
import 'package:money_mate/features/expenses/presentation/providers/expenses_providers.dart';
import 'package:money_mate/features/orders/domain/entities/customer_order.dart';
import 'package:money_mate/features/orders/presentation/providers/orders_providers.dart';
import 'package:money_mate/features/transactions/domain/entities/transaction_entry.dart';
import 'package:money_mate/features/transactions/presentation/providers/transactions_providers.dart';

import '../widget_test.dart';

void main() {
  testWidgets(
    'Reports screen renders cash movement, receivables, expense breakdown, and customer dues',
    (WidgetTester tester) async {
      final FakeAuthRepository fakeAuth = FakeAuthRepository(
        initialUser: const AppUser(
          uid: 'u1',
          fullName: 'Chara User',
          email: 'chara@example.com',
        ),
      );
      addTearDown(fakeAuth.dispose);

      final DateTime now = DateTime.now();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            allOrdersStreamProvider.overrideWithValue(
              AsyncData<List<CustomerOrder>>(<CustomerOrder>[
                CustomerOrder(
                  id: 'o1',
                  customerId: 'c1',
                  customerName: 'Kumar Stores',
                  orderNumber: 'ORD-001',
                  orderDate: now,
                  subtotalPaise: 800000,
                  discountPaise: 0,
                  taxPaise: 0,
                  totalPaise: 800000,
                  paidPaise: 0,
                ),
              ]),
            ),
            expensesStreamProvider.overrideWithValue(
              AsyncData<List<ExpenseRecord>>(<ExpenseRecord>[
                ExpenseRecord(
                  id: 'e1',
                  amountPaise: 20000,
                  categoryId: 'food',
                  categoryName: 'Food',
                  spentAt: now,
                  paymentMethod: PaymentMethod.upi,
                ),
              ]),
            ),
            transactionsStreamProvider.overrideWithValue(
              AsyncData<List<TransactionEntry>>(<TransactionEntry>[
                TransactionEntry(
                  id: 't1',
                  type: 'expense',
                  amountPaise: 20000,
                  occurredAt: now,
                  paymentMethod: PaymentMethod.upi,
                  contactName: 'Food',
                ),
              ]),
            ),
          ],
          child: const MoneyMateApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reports'));
      await tester.pumpAndSettle();

      expect(find.text('Cash Movement (Selected Period)'), findsOneWidget);
      expect(find.text('Receivables & Payables (Current)'), findsOneWidget);
      expect(find.text('₹8,000'), findsWidgets);
      expect(find.text('₹200'), findsWidgets);
    },
  );
}
