import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:local_review/core/errors/app_exception.dart';

abstract interface class PhotoPicker {
  /// Lets the user choose up to [limit] photos. Empty when cancelled.
  Future<List<Uint8List>> pick({required int limit});
}

/// Uses the system photo picker, which needs no permission to all photos.
class DevicePhotoPicker implements PhotoPicker {
  final _picker = ImagePicker();

  static const double _maxSide = 2048;
  static const _quality = 85;

  @override
  Future<List<Uint8List>> pick({required int limit}) async {
    try {
      final files = limit == 1
          ? [
              ?await _picker.pickImage(
                source: ImageSource.gallery,
                maxWidth: _maxSide,
                maxHeight: _maxSide,
                imageQuality: _quality,
                requestFullMetadata: false,
              ),
            ]
          : await _picker.pickMultiImage(
              limit: limit,
              maxWidth: _maxSide,
              maxHeight: _maxSide,
              imageQuality: _quality,
              requestFullMetadata: false,
            );
      // Some systems ignore the limit.
      return await Future.wait(files.take(limit).map((f) => f.readAsBytes()));
    } on PlatformException {
      throw const UnexpectedException();
    }
  }
}

final photoPickerProvider = Provider<PhotoPicker>((_) => DevicePhotoPicker());
