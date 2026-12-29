import 'package:local_review/shared/paging/next_page.dart';
import 'package:local_review/shared/paging/paged_notifier.dart';
import 'package:local_review/shared/widgets/load_error.dart';
import 'package:material_ui/material_ui.dart';

/// A list that loads page by page and can be pulled down to load again.
class PagedList<T extends Object> extends StatelessWidget {
  const PagedList({
    required this.state,
    required this.controller,
    required this.itemBuilder,
    required this.empty,
    this.padding,
    super.key,
  });

  final PagedState<T> state;
  final PagedNotifier<T> controller;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget empty;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final items = state.items;
    if (items.isEmpty) {
      if (state.error case final error?) {
        return LoadError(error: error, onRetry: controller.loadMore);
      }
      if (!state.hasMore) return empty;
    }
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView.builder(
        padding: padding,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: items.length + (state.hasMore ? 1 : 0),
        itemBuilder: (context, index) => index < items.length
            ? itemBuilder(context, items[index])
            : NextPage(state: state, onLoad: controller.loadMore),
      ),
    );
  }
}
