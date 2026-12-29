import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/features/moderation/data/moderation_repository.dart';
import 'package:local_review/features/moderation/domain/moderation.dart';
import 'package:local_review/shared/paging/paged_notifier.dart';

class PendingPlacesController extends PagedNotifier<ModeratedPlace> {
  @override
  Future<ResultPage<ModeratedPlace>> fetchPage(
    String? cursor,
    CancelToken cancelToken,
  ) => ref
      .read(moderationRepositoryProvider)
      .fetchPlaces(cursor: cursor, cancelToken: cancelToken);
}

final pendingPlacesProvider =
    NotifierProvider.autoDispose<
      PendingPlacesController,
      PagedState<ModeratedPlace>
    >(PendingPlacesController.new);

class OpenReportsController extends PagedNotifier<ContentReport> {
  @override
  Future<ResultPage<ContentReport>> fetchPage(
    String? cursor,
    CancelToken cancelToken,
  ) => ref
      .read(moderationRepositoryProvider)
      .fetchReports(cursor: cursor, cancelToken: cancelToken);
}

final openReportsProvider =
    NotifierProvider.autoDispose<
      OpenReportsController,
      PagedState<ContentReport>
    >(OpenReportsController.new);

class PendingSuggestionsController extends PagedNotifier<EditSuggestion> {
  @override
  Future<ResultPage<EditSuggestion>> fetchPage(
    String? cursor,
    CancelToken cancelToken,
  ) => ref
      .read(moderationRepositoryProvider)
      .fetchSuggestions(cursor: cursor, cancelToken: cancelToken);
}

final pendingSuggestionsProvider =
    NotifierProvider.autoDispose<
      PendingSuggestionsController,
      PagedState<EditSuggestion>
    >(PendingSuggestionsController.new);
