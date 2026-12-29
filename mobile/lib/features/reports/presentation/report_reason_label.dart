import 'package:local_review/l10n/app_localizations.dart';

/// Names a reason as the API sends it.
String reportReasonLabel(AppLocalizations l10n, String reason) =>
    switch (reason) {
      'INCORRECT_INFORMATION' => l10n.reasonIncorrect,
      'DUPLICATE' => l10n.reasonDuplicate,
      'CLOSED_OR_REMOVED' => l10n.reasonClosed,
      'INAPPROPRIATE_CONTENT' => l10n.reasonInappropriate,
      'SPAM' => l10n.reasonSpam,
      _ => l10n.reasonOther,
    };
