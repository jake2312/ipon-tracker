import 'package:ipon_tracker/domain/entities/app_transaction.dart';
import 'package:ipon_tracker/domain/repositories/tracker_repository.dart';

class UpdateTransactionUseCase {
  const UpdateTransactionUseCase(this._repository);

  final TrackerRepository _repository;

  Future<void> call(String uid, AppTransaction transaction) {
    return _repository.updateTransaction(uid, transaction);
  }
}
