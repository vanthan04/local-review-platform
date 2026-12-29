import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';

@immutable
class PagedState<T> {
  const PagedState({this.items = const [], this.hasMore = true, this.error});

  final List<T> items;
  final bool hasMore;

  /// Why the next page is missing.
  final AppException? error;
}

typedef ResultPage<T> = ({List<T> items, String? nextCursor});

/// Loads a list page by page, and starts again when [watchInputs] changes.
abstract class PagedNotifier<T> extends Notifier<PagedState<T>> {
  String? _cursor;
  CancelToken? _request;

  /// Watches the providers that decide what is in the list.
  void watchInputs() {}

  Future<ResultPage<T>> fetchPage(String? cursor, CancelToken cancelToken);

  @override
  PagedState<T> build() {
    watchInputs();
    ref.onDispose(() => _request?.cancel());
    _cursor = null;
    _request = null;
    return PagedState<T>();
  }

  Future<void> loadMore() async {
    if (_request != null || !state.hasMore) return;
    final request = _request = CancelToken();
    if (state.error != null) state = PagedState(items: state.items);
    try {
      final page = await fetchPage(_cursor, request);
      if (request.isCancelled) return;
      _request = null;
      _cursor = page.nextCursor;
      state = PagedState(
        items: [...state.items, ...page.items],
        hasMore: _cursor != null,
      );
    } on AppException catch (error) {
      if (request.isCancelled) return;
      _request = null;
      state = PagedState(items: state.items, error: error);
    }
  }
}
