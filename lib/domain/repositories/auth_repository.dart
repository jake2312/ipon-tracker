import 'package:ipon_tracker/domain/entities/app_user.dart';

abstract class AuthRepository {
  Stream<AppUser?> authStateChanges();
  AppUser? currentUser();
  Future<void> signIn({
    required String email,
    required String password,
  });
  Future<void> register({
    required String email,
    required String password,
  });
  Future<void> signOut();
}
