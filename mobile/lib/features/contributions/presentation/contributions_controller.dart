import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/paging/paged_notifier.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../places/data/places_repository.dart';
import '../../places/domain/place.dart';
import '../../reviews/data/reviews_repository.dart';
import '../../reviews/domain/review.dart';
import '../data/activity_repository.dart';

class MyPlacesController extends PagedNotifier<MyPlace> {
  @override
  void watchInputs() =>
      ref.watch(authControllerProvider.select((auth) => auth.value?.id));

  @override
  Future<ResultPage<MyPlace>> fetchPage(
    String? cursor,
    CancelToken cancelToken,
  ) => ref
      .read(placesRepositoryProvider)
      .fetchMine(cursor: cursor, cancelToken: cancelToken);
}

final myPlacesProvider =
    NotifierProvider.autoDispose<MyPlacesController, PagedState<MyPlace>>(
      MyPlacesController.new,
    );

class MyReviewsController extends PagedNotifier<ReviewOfPlace> {
  @override
  void watchInputs() =>
      ref.watch(authControllerProvider.select((auth) => auth.value?.id));

  @override
  Future<ResultPage<ReviewOfPlace>> fetchPage(
    String? cursor,
    CancelToken cancelToken,
  ) => ref
      .read(reviewsRepositoryProvider)
      .fetchAllMine(cursor: cursor, cancelToken: cancelToken);
}

final myReviewsProvider =
    NotifierProvider.autoDispose<
      MyReviewsController,
      PagedState<ReviewOfPlace>
    >(MyReviewsController.new);

final contributionStatsProvider = FutureProvider.autoDispose<ContributionStats>(
  (ref) {
    ref.watch(authControllerProvider.select((auth) => auth.value?.id));
    return ref.watch(activityRepositoryProvider).fetchStats();
  },
  retry: (_, _) => null,
);

class ActivityController extends PagedNotifier<Activity> {
  @override
  void watchInputs() =>
      ref.watch(authControllerProvider.select((auth) => auth.value?.id));

  @override
  Future<ResultPage<Activity>> fetchPage(
    String? cursor,
    CancelToken cancelToken,
  ) => ref
      .read(activityRepositoryProvider)
      .fetchList(cursor: cursor, cancelToken: cancelToken);
}

final activityProvider =
    NotifierProvider.autoDispose<ActivityController, PagedState<Activity>>(
      ActivityController.new,
    );
