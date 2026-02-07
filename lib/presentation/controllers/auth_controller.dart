import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ipon_tracker/presentation/providers/app_providers.dart';

final authControllerProvider = StateNotifierProvider<AuthController, AsyncValue<void>>(
  (ref) => AuthController(ref),
);

class AuthController extends StateNotifier<AsyncValue<void>> {
  AuthController(this._ref) : super(const AsyncData(null));

  final Ref _ref;

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _ref.read(authRepositoryProvider).signIn(email: email.trim(), password: password),
    );
  }

  Future<void> register({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _ref.read(authRepositoryProvider).register(email: email.trim(), password: password),
    );
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _ref.read(authRepositoryProvider).signOut());
  }
}

String authErrorMessage(Object error) {
  if (error is FirebaseAuthException) {
    return error.message ?? error.code;
  }
  return error.toString();
}
