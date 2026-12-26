import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Selected image bytes and metadata returned by [ImagePickerService].
class PickedImageData {
  const PickedImageData({
    required this.bytes,
    required this.fileName,
  });

  final Uint8List bytes;
  final String fileName;
}

/// Abstracts camera/gallery picking for item photos and profile avatars.
class ImagePickerService {
  ImagePickerService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<PickedImageData?> pickImage(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1440,
      maxHeight: 1440,
      imageQuality: 82,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;
    return PickedImageData(bytes: bytes, fileName: file.name);
  }
}
