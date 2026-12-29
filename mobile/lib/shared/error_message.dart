import 'package:local_review/core/errors/app_exception.dart';
import 'package:local_review/l10n/app_localizations.dart';

/// Turns an error into text for the user.
String errorMessage(AppLocalizations l10n, Object error) => switch (error) {
  NetworkException() => l10n.errorNetwork,
  ApiException(code: 'INVALID_CREDENTIALS') => l10n.errorInvalidCredentials,
  ApiException(code: 'EMAIL_ALREADY_USED') => l10n.errorEmailUsed,
  ApiException(code: 'USERNAME_ALREADY_USED') => l10n.errorUsernameUsed,
  ApiException(code: 'RESET_TOKEN_INVALID') => l10n.errorResetCode,
  ApiException(code: 'RATE_LIMITED') => l10n.errorRateLimited,
  ApiException(code: 'VALIDATION_ERROR') => l10n.errorValidation,
  ApiException(code: 'CATEGORY_NOT_AVAILABLE') => l10n.errorCategory,
  ApiException(code: 'REVIEW_ALREADY_EXISTS') => l10n.errorReviewExists,
  ApiException(code: 'REPORT_ALREADY_EXISTS') => l10n.errorReportExists,
  ApiException(code: 'EDIT_SUGGESTION_PENDING') => l10n.errorSuggestionPending,
  NoChangesException() ||
  ApiException(code: 'NO_CHANGES') => l10n.errorNoChanges,
  ApiException(code: 'SELF_REVIEW_NOT_ALLOWED') => l10n.reviewOwnPlace,
  ApiException(code: 'UPLOAD_NOT_CONFIRMED') => l10n.errorPhotoExpired,
  InvalidPhotoException() ||
  ApiException(code: 'UPLOAD_INVALID') => l10n.errorPhotoInvalid,
  ApiException(code: 'PASSWORD_INCORRECT') => l10n.errorPasswordIncorrect,
  ApiException(code: 'PLACE_CHANGED') => l10n.errorPlaceChanged,
  ApiException(code: 'INVALID_STATUS_TRANSITION') => l10n.errorAlreadyDecided,
  ApiException(statusCode: 403) => l10n.errorForbidden,
  ApiException(statusCode: 404) => l10n.errorNotFound,
  ApiException(statusCode: 401) => l10n.errorSessionEnded,
  _ => l10n.errorUnexpected,
};
