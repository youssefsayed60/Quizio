import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// Picks a profile photo and encodes it as a compact JPEG base64 data URL.
class ProfilePhotoService {
  static const int _maxDimension = 512;
  static const int _maxEncodedBytes = 400 * 1024;

  final ImagePicker _imagePicker;

  ProfilePhotoService({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  Future<String?> pickFromGallery() => _pickAndEncode(ImageSource.gallery);

  Future<String?> pickFromCamera() => _pickAndEncode(ImageSource.camera);

  Future<String?> _pickAndEncode(ImageSource source) async {
    final picked = await _imagePicker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: _maxDimension.toDouble(),
      maxHeight: _maxDimension.toDouble(),
    );
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) {
      throw 'The selected image is empty.';
    }

    return encodeImageBytes(bytes);
  }

  String encodeImageBytes(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw 'Could not read the selected image.';
    }

    var image = _resizeToMaxDimension(
      img.bakeOrientation(decoded),
      _maxDimension,
    );
    var quality = 85;
    Uint8List encoded = Uint8List(0);

    for (var attempt = 0; attempt < 5; attempt++) {
      encoded = img.encodeJpg(image, quality: quality);
      if (encoded.lengthInBytes <= _maxEncodedBytes) break;

      quality = math.max(55, quality - 15);
      image = _resizeToMaxDimension(
        image,
        math.max(192, (image.width * 0.8).round()),
      );
    }

    return 'data:image/jpeg;base64,${base64Encode(encoded)}';
  }

  img.Image _resizeToMaxDimension(img.Image image, int maxDimension) {
    if (image.width <= maxDimension && image.height <= maxDimension) {
      return image;
    }

    final ratio = math.min(
      maxDimension / image.width,
      maxDimension / image.height,
    );
    final width = math.max(1, (image.width * ratio).round());
    final height = math.max(1, (image.height * ratio).round());

    return img.copyResize(
      image,
      width: width,
      height: height,
      interpolation: img.Interpolation.average,
    );
  }
}
