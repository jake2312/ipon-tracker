import 'package:ipon_tracker/domain/entities/streak_stats.dart';
import 'package:ipon_tracker/domain/repositories/tracker_repository.dart';

class GetStreakStatsUseCase {
  const GetStreakStatsUseCase(this._repository);

  final TrackerRepository _repository;

  Future<StreakStats> call(
    String uid, {
    required String goalId,
    required DateTime month,
  }) {
    return _repository.getStreakStats(uid, goalId: goalId, month: month);
  }
}
