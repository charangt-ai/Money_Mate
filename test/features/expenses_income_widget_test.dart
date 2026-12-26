import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_mate/app/app.dart';
import 'package:money_mate/core/constants/finance_enums.dart';
import 'package:money_mate/features/authentication/domain/entities/app_user.dart';
import 'package:money_mate/features/authentication/presentation/providers/auth_providers.dart';
import 'package:money_mate/features/expenses/domain/entities/expense_record.dart';
import 'package:money_mate/features/expenses/presentation/providers/expenses_providers.dart';
import 'package:money_mate/features/income/domain/entities/income_record.dart';
import 'package:money_mate/features/income/presentation/providers/income_providers.dart';

import '../widget_test.dart';

void main() {
  testWidgets(
    'Dashboard shows live Today Expenses, Month Expenses, and Other Income',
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
      final List<ExpenseRecord> expenses = <ExpenseRecord>[
        ExpenseRecord(
          id: 'e1',
          amountPaise: 20000, // ₹200 today
          categoryId: 'food',
          categoryName: 'Food',
          spentAt: now,
          paymentMethod: PaymentMethod.upi,
        ),
        ExpenseRecord(
          id: 'e2',
          amountPaise: 30000, // ₹300 earlier this month (or same month)
          categoryId: 'transport',
          categoryName: 'Transport',
          spentAt: DateTime(now.year, now.month, 1),
          paymentMethod: PaymentMethod.cash,
        ),
      ];

      final List<IncomeRecord> incomes = <IncomeRecord>[
        IncomeRecord(
          id: 'i1',
          amountPaise: 2500000, // ₹25,000
          source: 'Freelance',
          receivedAt: now,
          paymentMethod: PaymentMethod.bankTransfer,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            expensesStreamProvider.overrideWithValue(
              AsyncData<List<ExpenseRecord>>(expenses),
            ),
            incomesStreamProvider.overrideWithValue(
              AsyncData<List<IncomeRecord>>(incomes),
            ),
          ],
          child: const MoneyMateApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Today's expenses: ₹200 (or ₹500 if today is the 1st of the month)
      final int expectedToday = now.day == 1 ? 500 : 200;
      expect(find.text('₹$expectedToday'), findsOneWidget);
      expect(find.text('₹500'), findsWidgets);
      expect(find.text('₹25,000'), findsOneWidget);

      await tester.tap(find.text("Today's Expenses"));
      await tester.pumpAndSettle();

      expect(find.text('Expenses'), findsOneWidget);
      expect(find.text('Food'), findsOneWidget);
    },
  );
}
