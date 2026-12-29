import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/errors/app_exception.dart';
import 'package:local_review/features/auth/presentation/auth_controller.dart';
import 'package:local_review/features/favorites/data/favorites_repository.dart';
import 'package:local_review/features/places/domain/place.dart';
import 'package:local_review/features/telemetry/data/telemetry_repository.dart';
import 'package:local_review/features/telemetry/presentation/telemetry_controller.dart';
import 'package:local_review/shared/paging/paged_notifier.dart';

class SavedPlacesController extends PagedNotifier<PlaceSummary> {
  @override
  void watchInputs() =>
      ref.watch(authControllerProvider.select((auth) => auth.value?.id));

  @override
  Future<ResultPage<PlaceSummary>> fetchPage(
    String? cursor,
    CancelToken cancelToken,
  ) => ref
      .read(favoritesRepositoryProvider)
      .fetchList(cursor: cursor, cancelToken: cancelToken);
}

final savedPlacesProvider =
    NotifierProvider.autoDispose<
      SavedPlacesController,
      PagedState<PlaceSummary>
    >(SavedPlacesController.new);

/// Whether the signed-in user saved this place.
class SavedController extends AsyncNotifier<bool> {
  SavedController(this._placeId);

  final String _placeId;
  bool _busy = false;

  @override
  Future<bool> build() async {
    final userId = await ref.watch(
      authControllerProvider.selectAsync((user) => user?.id),
    );
    if (userId == null) return false;
    return ref.watch(favoritesRepositoryProvider).isSaved(_placeId);
  }

  /// Shows the change at once, and takes it back when it fails.
  Future<void> toggle() async {
    final before = state.value;
    if (before == null || _busy) return;
    _busy = true;
    state = AsyncData(!before);
    try {
      await ref
          .read(favoritesRepositoryProvider)
          .setSaved(_placeId, saved: !before);
      if (!ref.mounted) return;
      ref.invalidate(savedPlacesProvider);
      if (!before) {
        ref
            .read(telemetryProvider.notifier)
            .track(AppEvent.placeFavorited, placeId: _placeId);
      }
    } on AppException {
      if (ref.mounted) state = AsyncData(before);
      rethrow;
    } finally {
      _busy = false;
    }
  }
}

final savedProvider = AsyncNotifierProvider.autoDispose
    .family<SavedController, bool, String>(
      SavedController.new,
      retry: (_, _) => null,
    );
