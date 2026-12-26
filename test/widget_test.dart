import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_mate/app/app.dart';
import 'package:money_mate/features/authentication/domain/entities/app_user.dart';
import 'package:money_mate/features/authentication/domain/repositories/auth_repository.dart';
import 'package:money_mate/features/authentication/presentation/providers/auth_providers.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AppUser? initialUser}) : _currentUser = initialUser {
    _controller.add(_currentUser);
  }

  final StreamController<AppUser?> _controller =
      StreamController<AppUser?>.broadcast();
  AppUser? _currentUser;

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _currentUser = AppUser(
      uid: 'user-1',
      fullName: 'Rahul Sharma',
      email: email.trim(),
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AppUser> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _currentUser = AppUser(
      uid: 'user-1',
      fullName: fullName.trim(),
      email: email.trim(),
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {}

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  void dispose() {
    _controller.close();
  }
}

void main() {
  testWidgets('unauthenticated user sees LoginScreen and validates fields', (
    WidgetTester tester,
  ) async {
    final FakeAuthRepository fakeRepo = FakeAuthRepository();
    addTearDown(fakeRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
        child: const MoneyMateApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to MoneyMate'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pump();

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'rahul@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'secret123',
    );
    final Finder signInButton = find.widgetWithText(FilledButton, 'Sign In');
    await tester.ensureVisible(signInButton);
    await tester.tap(signInButton);
    await tester.pumpAndSettle();

    expect(find.text('Hi, Rahul'), findsOneWidget);
    expect(find.text('Total Receivable'), findsOneWidget);
  });

  testWidgets(
    'authenticated user sees Dashboard and 5 bottom nav destinations',
    (WidgetTester tester) async {
      final FakeAuthRepository fakeRepo = FakeAuthRepository(
        initialUser: const AppUser(
          uid: 'user-1',
          fullName: 'Anita Verma',
          email: 'anita@example.com',
        ),
      );
      addTearDown(fakeRepo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
          child: const MoneyMateApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hi, Anita'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('People'), findsOneWidget);
      expect(find.text('Transactions'), findsOneWidget);
      expect(find.text('Reports'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Anita Verma'), findsOneWidget);
      expect(find.text('anita@example.com'), findsOneWidget);
    },
  );
}
