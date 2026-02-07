import 'package:ipon_tracker/domain/repositories/tracker_repository.dart';

class DeleteTransactionUseCase {
  const DeleteTransactionUseCase(this._repository);

  final TrackerRepository _repository;

  Future<void> call(String uid, String txId) {
    return _repository.deleteTransaction(uid, txId);
  }
}
