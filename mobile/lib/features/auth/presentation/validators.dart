import 'package:local_review/l10n/app_localizations.dart';

/// Early feedback only. The API makes the final decision.
class Validators {
  const Validators(this._l10n);

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _username = RegExp(r'^[a-z0-9_]{3,30}$');

  final AppLocalizations _l10n;

  String? required(String? value) =>
      (value ?? '').trim().isEmpty ? _l10n.fieldRequired : null;

  String? email(String? value) =>
      _email.hasMatch((value ?? '').trim()) ? null : _l10n.fieldEmailInvalid;

  String? newPassword(String? value) =>
      (value ?? '').length < 8 ? _l10n.fieldPasswordShort : null;

  String? username(String? value) =>
      _username.hasMatch((value ?? '').trim().toLowerCase())
      ? null
      : _l10n.fieldUsernameInvalid;
}
