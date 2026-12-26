import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/services/firebase_service.dart';
import '../../data/repositories/firebase_auth_repository.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

/// Fallback repository used when Firebase has not been configured yet.
class _UnconfiguredAuthRepository implements AuthRepository {
  static const AuthException _notConfiguredError = AuthException(
    'Firebase is not configured yet. Run "flutterfire configure" and restart the app.',
  );

  @override
  Stream<AppUser?> authStateChanges() => Stream<AppUser?>.value(null);

  @override
  AppUser? get currentUser => null;

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    throw _notConfiguredError;
  }

  @override
  Future<AppUser> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    throw _notConfiguredError;
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    throw _notConfiguredError;
  }

  @override
  Future<void> signOut() async {}
}

final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>((Ref ref) {
      if (!FirebaseService.isInitialized) {
        return _UnconfiguredAuthRepository();
      }
      return FirebaseAuthRepository(
        firebaseAuth: FirebaseAuth.instance,
        firestore: FirebaseFirestore.instance,
      );
    });

final StreamProvider<AppUser?> authStateProvider = StreamProvider<AppUser?>((
  Ref ref,
) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

class AuthController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> signIn({required String email, required String password}) async {
    state = const AsyncLoading<void>();
    state = await AsyncValue.guard(() async {
      await ref
          .read(authRepositoryProvider)
          .signInWithEmail(email: email, password: password);
    });
    return !state.hasError;
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading<void>();
    state = await AsyncValue.guard(() async {
      await ref
          .read(authRepositoryProvider)
          .registerWithEmail(
            fullName: fullName,
            email: email,
            password: password,
          );
    });
    return !state.hasError;
  }

  Future<bool> sendPasswordReset({required String email}) async {
    state = const AsyncLoading<void>();
    state = await AsyncValue.guard(() async {
      await ref
          .read(authRepositoryProvider)
          .sendPasswordResetEmail(email: email);
    });
    return !state.hasError;
  }

  Future<void> signOut() async {
    state = const AsyncLoading<void>();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).signOut();
    });
  }
}

final AsyncNotifierProvider<AuthController, void> authControllerProvider =
    AsyncNotifierProvider.autoDispose<AuthController, void>(AuthController.new);
