import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ipon_tracker/domain/entities/app_transaction.dart';
import 'package:ipon_tracker/presentation/providers/app_providers.dart';

final transactionControllerProvider = StateNotifierProvider<TransactionController, AsyncValue<void>>(
  (ref) => TransactionController(ref),
);

class TransactionController extends StateNotifier<AsyncValue<void>> {
  TransactionController(this._ref) : super(const AsyncData(null));

  final Ref _ref;
  final Random _random = Random();

  Future<void> addTransaction({
    required String uid,
    required String goalId,
    required TransactionType type,
    required double amount,
    DateTime? date,
    DateTime? distributionStartDate,
    String? contributor,
    String? note,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final tx = AppTransaction(
        id: _generateId('tx'),
        goalId: goalId,
        type: type,
        amount: amount,
        date: date,
        distributionStartDate: distributionStartDate,
        contributor: contributor?.trim().isEmpty ?? true ? null : contributor?.trim(),
        note: note?.trim().isEmpty ?? true ? null : note?.trim(),
        createdAt: DateTime.now(),
      );
      await _ref.read(addTransactionUseCaseProvider)(uid, tx);
    });
  }

  Future<void> updateTransaction({
    required String uid,
    required AppTransaction transaction,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _ref.read(updateTransactionUseCaseProvider)(uid, transaction),
    );
  }

  Future<void> deleteTransaction({
    required String uid,
    required String txId,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _ref.read(deleteTransactionUseCaseProvider)(uid, txId),
    );
  }

  String _generateId(String prefix) {
    final now = DateTime.now().microsecondsSinceEpoch;
    final salt = _random.nextInt(999999).toString().padLeft(6, '0');
    return '${prefix}_$now$salt';
  }
}
