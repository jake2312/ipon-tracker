import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ipon_tracker/presentation/providers/app_providers.dart';

final settingsControllerProvider = StateNotifierProvider<SettingsController, AsyncValue<void>>(
  (ref) => SettingsController(ref),
);

class SettingsController extends StateNotifier<AsyncValue<void>> {
  SettingsController(this._ref) : super(const AsyncData(null));

  final Ref _ref;

  Future<void> addContributor({
    required String uid,
    required String name,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _ref.read(trackerRepositoryProvider).addContributor(uid, name));
  }

  Future<void> deleteContributor({
    required String uid,
    required String name,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _ref.read(trackerRepositoryProvider).deleteContributor(uid, name));
  }
}
