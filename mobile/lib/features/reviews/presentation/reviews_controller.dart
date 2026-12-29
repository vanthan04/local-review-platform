import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/features/auth/presentation/auth_controller.dart';
import 'package:local_review/features/contributions/presentation/contributions_controller.dart';
import 'package:local_review/features/places/data/places_repository.dart';
import 'package:local_review/features/reviews/data/reviews_repository.dart';
import 'package:local_review/features/reviews/domain/review.dart';
import 'package:local_review/shared/paging/paged_notifier.dart';

typedef ReviewQuery = ({String placeId, ReviewSort sort});

class ReviewListController extends PagedNotifier<Review> {
  ReviewListController(this._query);

  final ReviewQuery _query;

  @override
  Future<ResultPage<Review>> fetchPage(
    String? cursor,
    CancelToken cancelToken,
  ) => ref
      .read(reviewsRepositoryProvider)
      .fetchList(
        _query.placeId,
        sort: _query.sort,
        cursor: cursor,
        cancelToken: cancelToken,
      );
}

final reviewListProvider = NotifierProvider.autoDispose
    .family<ReviewListController, PagedState<Review>, ReviewQuery>(
      ReviewListController.new,
    );

/// Signed-out users may start writing: the router asks them to sign in.
final myReviewProvider = FutureProvider.autoDispose.family<MyReview, String>((
  ref,
  placeId,
) async {
  final userId = await ref.watch(
    authControllerProvider.selectAsync((user) => user?.id),
  );
  if (userId == null) return const MyReview();
  return ref.watch(reviewsRepositoryProvider).fetchMine(placeId);
}, retry: (_, _) => null);

/// Loads everything that a changed review affects again.
void refreshReviews(WidgetRef ref, String placeId) => ref
  ..invalidate(myReviewProvider(placeId))
  ..invalidate(reviewListProvider)
  ..invalidate(myReviewsProvider)
  ..invalidate(contributionStatsProvider)
  ..invalidate(placeProvider(placeId));
