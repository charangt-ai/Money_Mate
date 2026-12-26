import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_mate/app/app.dart';
import 'package:money_mate/core/constants/finance_enums.dart';
import 'package:money_mate/features/authentication/domain/entities/app_user.dart';
import 'package:money_mate/features/authentication/presentation/providers/auth_providers.dart';
import 'package:money_mate/features/contacts/domain/entities/contact.dart';
import 'package:money_mate/features/contacts/presentation/providers/contacts_providers.dart';
import 'package:money_mate/features/lending/domain/entities/lending_record.dart';
import 'package:money_mate/features/lending/presentation/providers/lending_providers.dart';
import 'package:money_mate/features/orders/domain/entities/customer_order.dart';
import 'package:money_mate/features/orders/presentation/providers/orders_providers.dart';

import '../widget_test.dart';

void main() {
  testWidgets(
    'Dashboard shows combined Total Receivable (lending + customer due) and Customers tab shows customer due',
    (WidgetTester tester) async {
      final FakeAuthRepository fakeAuth = FakeAuthRepository(
        initialUser: const AppUser(
          uid: 'u1',
          fullName: 'Chara User',
          email: 'chara@example.com',
        ),
      );
      addTearDown(fakeAuth.dispose);

      final List<Contact> contacts = <Contact>[
        const Contact(
          id: 'cust-1',
          name: 'Kumar Stores',
          phone: '9876543210',
          roles: <String>['customer'],
        ),
      ];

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

      final List<CustomerOrder> orders = <CustomerOrder>[
        CustomerOrder(
          id: 'o1',
          customerId: 'cust-1',
          customerName: 'Kumar Stores',
          orderNumber: 'ORD-001',
          orderDate: DateTime(2026, 12, 1),
          subtotalPaise: 1000000,
          discountPaise: 0,
          taxPaise: 0,
          totalPaise: 1000000,
          paidPaise: 500000,
          status: RecordStatus.partiallyPaid,
        ),
        CustomerOrder(
          id: 'o2',
          customerId: 'cust-1',
          customerName: 'Kumar Stores',
          orderNumber: 'ORD-002',
          orderDate: DateTime(2026, 12, 2),
          subtotalPaise: 300000,
          discountPaise: 0,
          taxPaise: 0,
          totalPaise: 300000,
          paidPaise: 0,
          status: RecordStatus.unpaid,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            contactsStreamProvider.overrideWithValue(
              AsyncData<List<Contact>>(contacts),
            ),
            lendingsStreamProvider.overrideWithValue(
              AsyncData<List<LendingRecord>>(lendings),
            ),
            allOrdersStreamProvider.overrideWithValue(
              AsyncData<List<CustomerOrder>>(orders),
            ),
          ],
          child: const MoneyMateApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Lending (₹5,000) + Customer Due (₹8,000) = Total Receivable ₹13,000
      expect(find.text('₹13,000'), findsOneWidget);
      expect(find.text('₹8,000'), findsOneWidget);

      await tester.tap(find.text('People'));
      await tester.pumpAndSettle();

      expect(find.text('Kumar Stores'), findsOneWidget);
      expect(find.text('₹8,000'), findsWidgets);
    },
  );
}
