import 'package:firebase_auth/firebase_auth.dart';
import 'package:ipon_tracker/data/datasources/firebase_auth_datasource.dart';
import 'package:ipon_tracker/domain/entities/app_user.dart';
import 'package:ipon_tracker/domain/repositories/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._dataSource);

  final FirebaseAuthDataSource _dataSource;

  @override
  Stream<AppUser?> authStateChanges() {
    return _dataSource.authStateChanges().map(_mapUser);
  }

  @override
  AppUser? currentUser() {
    return _mapUser(_dataSource.currentUser);
  }

  @override
  Future<void> register({
    required String email,
    required String password,
  }) {
    return _dataSource.register(email: email, password: password);
  }

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) {
    return _dataSource.signIn(email: email, password: password);
  }

  @override
  Future<void> signOut() => _dataSource.signOut();

  AppUser? _mapUser(User? user) {
    if (user == null) {
      return null;
    }
    return AppUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
    );
  }
}
