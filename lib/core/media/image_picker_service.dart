import 'dart:io';

import 'package:image_picker/image_picker.dart';

abstract interface class ImagePickerService {
  Future<File?> pick({required ImageSource source});
}

class ImagePickerServiceImpl implements ImagePickerService {
  ImagePickerServiceImpl({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<File?> pick({required ImageSource source}) async {
    final image = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
    );
    return image == null ? null : File(image.path);
  }
}
