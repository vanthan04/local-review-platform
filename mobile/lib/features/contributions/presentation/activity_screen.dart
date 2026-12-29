import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/app/routes.dart';
import 'package:local_review/features/contributions/data/activity_repository.dart';
import 'package:local_review/features/contributions/presentation/contributions_controller.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/paging/paged_list.dart';
import 'package:local_review/shared/widgets/empty_state.dart';
import 'package:material_ui/material_ui.dart';

class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  static (IconData, String) _describe(AppLocalizations l10n, Activity item) {
    final name = item.placeName;
    return switch (item.type) {
      'PLACE_APPROVE' => (
        Icons.check_circle_outline,
        l10n.actPlaceApproved(name),
      ),
      'PLACE_REJECT' => (Icons.cancel_outlined, l10n.actPlaceRejected(name)),
      'PLACE_ARCHIVE' => (Icons.archive_outlined, l10n.actPlaceArchived(name)),
      'PLACE_RESTORE' => (Icons.restore, l10n.actPlaceRestored(name)),
      'PLACE_EDIT' => (Icons.edit_outlined, l10n.actPlaceEdited(name)),
      'REVIEW_HIDE' => (
        Icons.visibility_off_outlined,
        l10n.actReviewHidden(name),
      ),
      'REVIEW_REMOVE' => (Icons.cancel_outlined, l10n.actReviewRemoved(name)),
      'REVIEW_RESTORE' => (Icons.restore, l10n.actReviewRestored(name)),
      'REVIEW_RECEIVED' => (
        Icons.star_outline,
        l10n.actReviewReceived(name, item.rating ?? 0),
      ),
      'SUGGESTION_APPROVED' => (
        Icons.check_circle_outline,
        l10n.actSuggestionApproved(name),
      ),
      'SUGGESTION_REJECTED' => (
        Icons.cancel_outlined,
        l10n.actSuggestionRejected(name),
      ),
      'REPORT_RESOLVED' ||
      'REPORT_DISMISSED' => (Icons.flag_outlined, l10n.actReportHandled(name)),
      _ => (Icons.info_outline, name),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.activity)),
      body: PagedList(
        state: ref.watch(activityProvider),
        controller: ref.read(activityProvider.notifier),
        itemBuilder: (context, item) {
          final (icon, text) = _describe(l10n, item);
          return ListTile(
            key: ValueKey(item.id),
            leading: Icon(icon),
            title: Text(text),
            subtitle: Text(l10n.reviewDate(item.createdAt.toLocal())),
            onTap: () => context.push(
              AppRoutes.place(item.placeId, tab: AppRoutes.profile),
            ),
          );
        },
        empty: EmptyState(
          icon: Icons.notifications_none,
          message: l10n.activityEmpty,
        ),
      ),
    );
  }
}
