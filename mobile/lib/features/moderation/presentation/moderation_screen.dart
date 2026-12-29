import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/app/routes.dart';
import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/core/errors/app_exception.dart';
import 'package:local_review/features/auth/presentation/auth_controller.dart';
import 'package:local_review/features/explore/presentation/explore_controller.dart';
import 'package:local_review/features/moderation/data/moderation_repository.dart';
import 'package:local_review/features/moderation/domain/moderation.dart';
import 'package:local_review/features/moderation/presentation/moderation_controller.dart';
import 'package:local_review/features/moderation/presentation/reason_dialog.dart';
import 'package:local_review/features/places/data/places_repository.dart';
import 'package:local_review/features/places/domain/place.dart';
import 'package:local_review/features/reports/presentation/report_reason_label.dart';
import 'package:local_review/features/reviews/presentation/review_tile.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/error_message.dart';
import 'package:local_review/shared/paging/paged_list.dart';
import 'package:local_review/shared/paging/paged_notifier.dart';
import 'package:local_review/shared/widgets/empty_state.dart';
import 'package:material_ui/material_ui.dart';

/// What waits for a moderator. The API refuses these requests to others.
class ModerationScreen extends ConsumerWidget {
  const ModerationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isModerator =
        ref.watch(authControllerProvider).value?.isModerator ?? false;
    if (!isModerator) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.moderation)),
        body: EmptyState(
          icon: Icons.lock_outline,
          message: l10n.errorForbidden,
        ),
      );
    }
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.moderation),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.myPlaces),
              Tab(text: l10n.modReports),
              Tab(text: l10n.modSuggestions),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _Queue(
              provider: pendingPlacesProvider,
              itemBuilder: (item) =>
                  _PlaceItem(key: ValueKey(item.place.id), item: item),
            ),
            _Queue(
              provider: openReportsProvider,
              itemBuilder: (item) =>
                  _ReportItem(key: ValueKey(item.id), report: item),
            ),
            _Queue(
              provider: pendingSuggestionsProvider,
              itemBuilder: (item) =>
                  _SuggestionItem(key: ValueKey(item.id), suggestion: item),
            ),
          ],
        ),
      ),
    );
  }
}

class _Queue<C extends PagedNotifier<T>, T extends Object>
    extends ConsumerWidget {
  const _Queue({required this.provider, required this.itemBuilder});

  final NotifierProvider<C, PagedState<T>> provider;
  final Widget Function(T item) itemBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PagedList<T>(
    state: ref.watch(provider),
    controller: ref.read(provider.notifier),
    padding: const EdgeInsets.all(AppSpacing.md),
    itemBuilder: (_, item) => itemBuilder(item),
    empty: EmptyState(
      icon: Icons.task_alt,
      message: AppLocalizations.of(context).modEmpty,
    ),
  );
}

typedef _Decision = ({
  String label,

  /// Asks for a reason first, and passes it on.
  bool needsReason,
  Future<void> Function(String? reason) run,
});

/// One waiting item with the decisions a moderator can make.
class _DecisionCard extends StatefulWidget {
  const _DecisionCard({
    required this.children,
    required this.decisions,
    required this.onDone,
  });

  final List<Widget> children;

  /// The usual one last.
  final List<_Decision> decisions;

  /// Loads the queue again, also when the item turned out to have changed.
  final Future<void> Function() onDone;

  @override
  State<_DecisionCard> createState() => _DecisionCardState();
}

class _DecisionCardState extends State<_DecisionCard> {
  bool _busy = false;

  Future<void> _decide(_Decision decision) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final onDone = widget.onDone;
    String? reason;
    if (decision.needsReason) {
      reason = await showDialog<String>(
        context: context,
        builder: (_) => ReasonDialog(action: decision.label),
      );
      if (reason == null || !mounted) return;
    }
    setState(() => _busy = true);
    try {
      await decision.run(reason);
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(l10n.modDone)));
    } on AppException catch (error) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(errorMessage(l10n, error))));
    }
    await onDone();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          ...widget.children,
          OverflowBar(
            alignment: MainAxisAlignment.end,
            overflowAlignment: OverflowBarAlignment.end,
            spacing: AppSpacing.sm,
            children: [
              for (final decision in widget.decisions)
                if (decision == widget.decisions.last)
                  FilledButton(
                    onPressed: _busy ? null : () => _decide(decision),
                    child: Text(decision.label),
                  )
                else
                  TextButton(
                    onPressed: _busy ? null : () => _decide(decision),
                    child: Text(decision.label),
                  ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// What a moderator needs to know about a place.
class _PlaceDetails extends ConsumerWidget {
  const _PlaceDetails({required this.item});

  static const double _photoSize = 96;

  final ModeratedPlace item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final place = item.place;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Text(place.name, style: text.titleMedium),
        Text('${place.categoryName} · ${place.address}'),
        if (place.description case final description?) Text(description),
        if (place.imageUrls.isNotEmpty)
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (index, url) in place.imageUrls.indexed)
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Image.network(
                    url,
                    width: _photoSize,
                    height: _photoSize,
                    fit: BoxFit.cover,
                    cacheWidth: 288,
                    semanticLabel: l10n.photoOf(
                      index + 1,
                      place.imageUrls.length,
                    ),
                    errorBuilder: (_, _, _) => const SizedBox.square(
                      dimension: _photoSize,
                      child: Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
            ],
          ),
        Text(l10n.modSubmittedBy(item.submittedBy), style: text.bodySmall),
        if (item.similar.isNotEmpty) ...[
          Text(l10n.modSimilar, style: text.titleSmall),
          for (final similar in item.similar)
            Text(
              '${similar.name} · ${similar.address} · '
              '${l10n.distanceM(similar.distanceMeters)}'
              '${similar.status == PlaceStatus.pending ? ' · ${l10n.statusPending}' : ''}',
              style: text.bodySmall,
            ),
          if (item.duplicateReason case final reason?)
            Text(l10n.modDuplicateReason(reason), style: text.bodySmall),
        ],
        TextButton.icon(
          onPressed: () {
            ref.read(mapTargetProvider.notifier).set((
              placeId: place.id,
              position: place.position,
            ));
            context.go(AppRoutes.explore);
          },
          icon: const Icon(Icons.map_outlined),
          label: Text(l10n.viewOnMap),
        ),
      ],
    );
  }
}

class _PlaceItem extends ConsumerWidget {
  const _PlaceItem({required this.item, super.key});

  final ModeratedPlace item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(moderationRepositoryProvider);
    return _DecisionCard(
      onDone: ref.read(pendingPlacesProvider.notifier).refresh,
      decisions: [
        (
          label: l10n.modReject,
          needsReason: true,
          run: (reason) =>
              repository.decidePlace(item, 'REJECTED', reason: reason),
        ),
        (
          label: l10n.modApprove,
          needsReason: false,
          run: (_) => repository.decidePlace(item, 'PUBLISHED'),
        ),
      ],
      children: [_PlaceDetails(item: item)],
    );
  }
}

class _ReportItem extends ConsumerWidget {
  const _ReportItem({required this.report, super.key});

  final ContentReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final repository = ref.read(moderationRepositoryProvider);
    // Still works when the moderator leaves before the decision is saved.
    final container = ProviderScope.containerOf(context, listen: false);
    final place = report.place;
    final review = report.review;
    return _DecisionCard(
      onDone: ref.read(openReportsProvider.notifier).refresh,
      decisions: [
        (
          label: l10n.modDismiss,
          needsReason: true,
          run: (reason) =>
              repository.closeReport(report.id, 'DISMISSED', reason!),
        ),
        (
          label: l10n.modResolve,
          needsReason: true,
          run: (reason) =>
              repository.closeReport(report.id, 'RESOLVED', reason!),
        ),
        if (report.isVisible)
          (
            label: place != null ? l10n.modArchive : l10n.modHide,
            needsReason: true,
            run: (reason) async {
              if (place != null) {
                await repository.decidePlace(place, 'ARCHIVED', reason: reason);
                container.invalidate(placeProvider(place.place.id));
              } else {
                await repository.hideReview(review!.id, reason!);
              }
              await repository.closeReport(report.id, 'RESOLVED', reason!);
            },
          ),
      ],
      children: [
        Text(reportReasonLabel(l10n, report.reason), style: text.titleMedium),
        if (report.description case final description?) Text(description),
        Text(l10n.modReportedBy(report.reportedBy), style: text.bodySmall),
        const Divider(),
        if (place != null) _PlaceDetails(item: place),
        if (review != null) ...[
          if (report.reviewPlaceName case final name?)
            Text(name, style: text.titleSmall),
          ReviewTile(review: review),
        ],
        if (!report.isVisible) Text(l10n.modNotVisible),
      ],
    );
  }
}

class _SuggestionItem extends ConsumerWidget {
  const _SuggestionItem({required this.suggestion, super.key});

  final EditSuggestion suggestion;

  static String _position(Map<String, dynamic> values, Place place) {
    final latitude = values['latitude'] as num? ?? place.position.latitude;
    final longitude = values['longitude'] as num? ?? place.position.longitude;
    return '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final repository = ref.read(moderationRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    final changes = suggestion.changes;
    final previous = suggestion.previous;
    final place = suggestion.place.place;
    return _DecisionCard(
      onDone: ref.read(pendingSuggestionsProvider.notifier).refresh,
      decisions: [
        (
          label: l10n.modReject,
          needsReason: true,
          run: (reason) => repository.rejectSuggestion(suggestion.id, reason!),
        ),
        (
          label: l10n.modApprove,
          needsReason: false,
          run: (_) async {
            await repository.approveSuggestion(suggestion.id);
            container.invalidate(placeProvider(place.id));
          },
        ),
      ],
      children: [
        Text(place.name, style: text.titleMedium),
        for (final (key, label) in [
          ('name', l10n.placeName),
          ('address', l10n.address),
        ])
          if (changes[key] case final String value)
            _Change(
              label: label,
              before: previous[key] as String,
              after: value,
            ),
        if (changes.containsKey('latitude') || changes.containsKey('longitude'))
          _Change(
            label: l10n.modPosition,
            before: _position(previous, place),
            after: _position(changes, place),
          ),
        if (suggestion.note case final note?) Text(l10n.modNote(note)),
        Text(
          l10n.modSubmittedBy(suggestion.submittedBy),
          style: text.bodySmall,
        ),
      ],
    );
  }
}

class _Change extends StatelessWidget {
  const _Change({
    required this.label,
    required this.before,
    required this.after,
  });

  final String label;
  final String before;
  final String after;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodySmall),
        Text(
          before,
          style: const TextStyle(decoration: TextDecoration.lineThrough),
        ),
        Text(after, style: text.bodyLarge),
      ],
    );
  }
}
