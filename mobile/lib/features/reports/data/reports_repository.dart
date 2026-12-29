import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/network/api_client.dart';

enum ReportReason {
  incorrectInformation('INCORRECT_INFORMATION'),
  duplicate('DUPLICATE'),
  closedOrRemoved('CLOSED_OR_REMOVED'),
  inappropriateContent('INAPPROPRIATE_CONTENT'),
  spam('SPAM'),
  other('OTHER');

  const ReportReason(this.apiValue);

  final String apiValue;
}

enum ReportTarget {
  place('places', ReportReason.values),
  review('reviews', [
    ReportReason.incorrectInformation,
    ReportReason.inappropriateContent,
    ReportReason.spam,
    ReportReason.other,
  ]);

  const ReportTarget(this._path, this.reasons);

  final String _path;

  /// The reasons that make sense for it.
  final List<ReportReason> reasons;
}

class ReportsRepository {
  const ReportsRepository(this._dio);

  final Dio _dio;

  Future<void> send(
    ReportTarget target,
    String id, {
    required ReportReason reason,
    String? description,
  }) => guardApiCall(
    () => _dio.post<void>(
      '${target._path}/$id/report',
      data: {'reason': reason.apiValue, 'description': description},
    ),
  );
}

final reportsRepositoryProvider = Provider<ReportsRepository>(
  (ref) => ReportsRepository(ref.watch(dioProvider)),
);
