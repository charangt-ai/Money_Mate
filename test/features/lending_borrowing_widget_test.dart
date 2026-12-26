import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_mate/app/app.dart';
import 'package:money_mate/core/constants/finance_enums.dart';
import 'package:money_mate/features/authentication/domain/entities/app_user.dart';
import 'package:money_mate/features/authentication/presentation/providers/auth_providers.dart';
import 'package:money_mate/features/borrowing/domain/entities/borrowing_record.dart';
import 'package:money_mate/features/borrowing/presentation/providers/borrowing_providers.dart';
import 'package:money_mate/features/lending/domain/entities/lending_record.dart';
import 'package:money_mate/features/lending/presentation/providers/lending_providers.dart';
import 'package:money_mate/features/transactions/domain/entities/transaction_entry.dart';
import 'package:money_mate/features/transactions/presentation/providers/transactions_providers.dart';

import '../widget_test.dart';

void main() {
  testWidgets(
    'Dashboard reflects live lending receivable and borrowing payable',
    (WidgetTester tester) async {
      final FakeAuthRepository fakeAuth = FakeAuthRepository(
        initialUser: const AppUser(
          uid: 'u1',
          fullName: 'Chara User',
          email: 'chara@example.com',
        ),
      );
      addTearDown(fakeAuth.dispose);

      final List<LendingRecord> lendings = <LendingRecord>[
        LendingRecord(
          id: 'l1',
          contactId: 'c1',
          contactName: 'Rahul',
          principalAmountPaise: 1000000,
          repaidAmountPaise: 500000,
          date: DateTime(2026, 12, 1),
          paymentMethod: PaymentMethod.upi,
          status: RecordStatus.partiallyPaid,
        ),
      ];

      final List<BorrowingRecord> borrowings = <BorrowingRecord>[
        BorrowingRecord(
          id: 'b1',
          contactId: 'c2',
          contactName: 'Arjun',
          principalAmountPaise: 1500000,
          repaidAmountPaise: 500000,
          date: DateTime(2026, 12, 2),
          paymentMethod: PaymentMethod.cash,
          status: RecordStatus.partiallyPaid,
        ),
      ];

      final List<TransactionEntry> transactions = <TransactionEntry>[
        TransactionEntry(
          id: 't1',
          type: 'lending_repayment',
          amountPaise: 500000,
          occurredAt: DateTime(2026, 12, 3),
          paymentMethod: PaymentMethod.upi,
          contactName: 'Rahul',
          referenceType: 'lending',
          referenceId: 'l1',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            lendingsStreamProvider.overrideWithValue(
              AsyncData<List<LendingRecord>>(lendings),
            ),
            borrowingsStreamProvider.overrideWithValue(
              AsyncData<List<BorrowingRecord>>(borrowings),
            ),
            transactionsStreamProvider.overrideWithValue(
              AsyncData<List<TransactionEntry>>(transactions),
            ),
          ],
          child: const MoneyMateApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('₹5,000'), findsWidgets);
      expect(find.text('₹10,000'), findsOneWidget);

      await tester.tap(find.text('Transactions'));
      await tester.pumpAndSettle();
      expect(find.text('Repayment received'), findsWidgets);

      await tester.tap(find.text('People'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Money Given'));
      await tester.pumpAndSettle();

      expect(find.text('Rahul'), findsOneWidget);
      expect(find.text('Partially Paid'), findsOneWidget);
    },
  );
}
