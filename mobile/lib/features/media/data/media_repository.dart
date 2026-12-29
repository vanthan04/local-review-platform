import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/errors/app_exception.dart';
import 'package:local_review/core/network/api_client.dart';

enum MediaPurpose {
  placeImage('PLACE_IMAGE'),
  reviewImage('REVIEW_IMAGE'),
  avatar('AVATAR');

  const MediaPurpose(this.apiValue);

  final String apiValue;
}

class MediaRepository {
  const MediaRepository({required this._dio, required this._uploadDio});

  static const maxBytes = 5 * 1024 * 1024;

  final Dio _dio;
  final Dio _uploadDio;

  /// Uploads a photo and returns the ID to attach it with.
  Future<String> upload(
    Uint8List bytes,
    MediaPurpose purpose, {
    void Function(double progress)? onProgress,
  }) => guardApiCall(() async {
    final contentType = _contentTypeOf(bytes);
    if (contentType == null || bytes.length > maxBytes) {
      throw const InvalidPhotoException();
    }
    final response = await _dio.post<Map<String, dynamic>>(
      'media/presigned-url',
      data: {
        'fileName': 'photo.${contentType.split('/').last}',
        'contentType': contentType,
        'fileSize': bytes.length,
        'purpose': purpose.apiValue,
      },
    );
    final mediaId = response.data!['mediaId'] as String;
    await _uploadDio.put<void>(
      response.data!['uploadUrl'] as String,
      data: bytes,
      options: Options(
        contentType: contentType,
        responseType: ResponseType.plain,
      ),
      onSendProgress: (sent, _) => onProgress?.call(sent / bytes.length),
    );
    await _dio.post<void>('media/confirm', data: {'mediaId': mediaId});
    return mediaId;
  });

  /// The file name cannot be trusted, so this looks at the first bytes.
  static String? _contentTypeOf(Uint8List bytes) {
    bool has(int offset, List<int> expected) =>
        bytes.length >= offset + expected.length &&
        expected.indexed.every((e) => bytes[offset + e.$1] == e.$2);
    if (has(0, [0xff, 0xd8, 0xff])) return 'image/jpeg';
    if (has(0, [0x89, 0x50, 0x4e, 0x47])) return 'image/png';
    if (has(0, 'RIFF'.codeUnits) && has(8, 'WEBP'.codeUnits)) {
      return 'image/webp';
    }
    return null;
  }
}

final mediaRepositoryProvider = Provider<MediaRepository>(
  (ref) => MediaRepository(
    dio: ref.watch(dioProvider),
    uploadDio: ref.watch(uploadDioProvider),
  ),
);
