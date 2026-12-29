import 'dart:typed_data';

import 'package:local_review/core/errors/app_exception.dart';
import 'package:local_review/features/media/data/media_repository.dart';
import 'package:material_ui/material_ui.dart';

class PhotoUpload {
  PhotoUpload._(Uint8List this._bytes) : image = MemoryImage(_bytes);

  /// A photo that an earlier submission already uploaded.
  PhotoUpload.uploaded({required String url, required String this.mediaId})
    : _bytes = null,
      image = NetworkImage(url);

  final Uint8List? _bytes;
  final ImageProvider image;
  double progress = 0;
  String? mediaId;
  AppException? error;

  bool get isUploading => mediaId == null && error == null;
}

/// Photos of a form. Each one uploads as soon as it is chosen.
class PhotoUploads extends ChangeNotifier {
  PhotoUploads(
    this._repository, {
    required this.purpose,
    required this.limit,
    Iterable<PhotoUpload> initial = const [],
  }) : _photos = [...initial];

  final MediaRepository _repository;
  final MediaPurpose purpose;
  final int limit;

  final List<PhotoUpload> _photos;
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
        photo._bytes!,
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
