import 'package:dio/dio.dart';

/// Errors the UI can act on. API codes are documented in
/// docs/16-error-handling-and-api-conventions.md.
sealed class AppException implements Exception {
  const AppException();

  factory AppException.fromDio(DioException error) {
    final response = error.response;
    if (response == null) {
      return switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.connectionError => const NetworkException(),
        _ => const UnexpectedException(),
      };
    }

    final data = response.data;
    if (data is Map<String, dynamic> &&
        data['code'] is String &&
        data['message'] is String) {
      final details = data['details'];
      return ApiException(
        statusCode: response.statusCode ?? 0,
        code: data['code'] as String,
        message: data['message'] as String,
        requestId: data['requestId'] as String?,
        fieldErrors: {
          if (details is List)
            for (final detail in details.whereType<Map<String, dynamic>>())
              if (detail case {
                'field': final String field,
                'reason': final String reason,
              })
                field: reason,
        },
      );
    }
    return const UnexpectedException();
  }
}

/// The server could not be reached.
class NetworkException extends AppException {
  const NetworkException();
}

/// The API answered with its documented error format.
class ApiException extends AppException {
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.requestId,
    this.fieldErrors = const {},
  });

  final int statusCode;
  final String code;

  /// For diagnostics. Show users a localized message chosen from [code].
  final String message;
  final String? requestId;
  final Map<String, String> fieldErrors;

  @override
  String toString() => 'ApiException($statusCode $code, request $requestId)';
}

/// The photo has an unsupported format or is too large.
class InvalidPhotoException extends AppException {
  const InvalidPhotoException();
}

/// The form has the same values as before.
class NoChangesException extends AppException {
  const NoChangesException();
}

class UnexpectedException extends AppException {
  const UnexpectedException();
}
