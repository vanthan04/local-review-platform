import 'package:flutter/foundation.dart';

import '../../../core/errors/app_exception.dart';
import '../data/media_repository.dart';

class PhotoUpload {
  PhotoUpload._(this.bytes);

  final Uint8List bytes;
  double progress = 0;
  String? mediaId;
  AppException? error;

  bool get isUploading => mediaId == null && error == null;
}

/// Photos of a form. Each one uploads as soon as it is chosen.
class PhotoUploads extends ChangeNotifier {
  PhotoUploads(this._repository, {required this.purpose, required this.limit});

  final MediaRepository _repository;
  final MediaPurpose purpose;
  final int limit;

  final _photos = <PhotoUpload>[];
  bool _disposed = false;

  List<PhotoUpload> get photos => List.unmodifiable(_photos);
  int get remaining => limit - _photos.length;
  bool get isUploading => _photos.any((photo) => photo.isUploading);
  AppException? get error =>
      _photos.map((photo) => photo.error).nonNulls.firstOrNull;
  List<String> get mediaIds => [for (final photo in _photos) ?photo.mediaId];

  void addAll(Iterable<Uint8List> images) {
    final added = images.take(remaining).map(PhotoUpload._).toList();
    _photos.addAll(added);
    added.forEach(_upload);
  }

  void retry(PhotoUpload photo) => _upload(photo);

  void remove(PhotoUpload photo) {
    _photos.remove(photo);
    _notify();
  }

  Future<void> _upload(PhotoUpload photo) async {
    photo
      ..progress = 0
      ..error = null;
    _notify();
    try {
      photo.mediaId = await _repository.upload(
        photo.bytes,
        purpose,
        onProgress: (progress) {
          photo.progress = progress;
          _notify();
        },
      );
    } on AppException catch (error) {
      photo.error = error;
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
