import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/paging/paged_notifier.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../places/data/places_repository.dart';
import '../../places/domain/place.dart';
import '../../reviews/data/reviews_repository.dart';
import '../../reviews/domain/review.dart';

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
