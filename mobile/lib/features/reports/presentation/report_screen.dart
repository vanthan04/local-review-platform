import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/submit_form.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/reports_repository.dart';

/// Opens the report form, or signs in first and returns to [location].
void openReport(
  BuildContext context,
  WidgetRef ref, {
  required ReportTarget target,
  required String id,
  required String location,
}) {
  if (ref.read(authControllerProvider).value == null) {
    return context.go(AppRoutes.loginTo(location));
  }
  Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => ReportScreen(target: target, id: id),
    ),
  );
}

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({required this.target, required this.id, super.key});

  final ReportTarget target;
  final String id;

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  final _description = TextEditingController();
  ReportReason? _reason;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final description = _description.text.trim();
    await ref
        .read(reportsRepositoryProvider)
        .send(
          widget.target,
          widget.id,
          reason: _reason!,
          description: description.isEmpty ? null : description,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).reportSent)),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SubmitForm(
      title: switch (widget.target) {
        ReportTarget.place => l10n.reportPlace,
        ReportTarget.review => l10n.reportReview,
      },
      intro: l10n.reportIntro,
      submitLabel: l10n.sendReport,
      onSubmit: _submit,
      fields: [
        DropdownButtonFormField<ReportReason>(
          isExpanded: true,
          items: [
            for (final reason in widget.target.reasons)
              DropdownMenuItem(
                value: reason,
                child: Text(switch (reason) {
                  ReportReason.incorrectInformation => l10n.reasonIncorrect,
                  ReportReason.duplicate => l10n.reasonDuplicate,
                  ReportReason.closedOrRemoved => l10n.reasonClosed,
                  ReportReason.inappropriateContent => l10n.reasonInappropriate,
                  ReportReason.spam => l10n.reasonSpam,
                  ReportReason.other => l10n.reasonOther,
                }),
              ),
          ],
          onChanged: (reason) => _reason = reason,
          validator: (reason) => reason == null ? l10n.fieldRequired : null,
          decoration: InputDecoration(labelText: l10n.reportReason),
        ),
        TextFormField(
          controller: _description,
          validator: (value) {
            final length = (value ?? '').trim().length;
            final optional = length == 0 && _reason != ReportReason.other;
            return optional || length >= 5 ? null : l10n.fieldReasonShort;
          },
          maxLength: 500,
          minLines: 3,
          maxLines: 8,
          decoration: InputDecoration(labelText: l10n.reportDescription),
        ),
      ],
    );
  }
}
