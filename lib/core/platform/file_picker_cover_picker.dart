import 'dart:typed_data';

import 'package:alloy/core/platform/cover_picker.dart';
import 'package:file_picker/file_picker.dart';

/// [CoverPicker] backed by the native file picker.
final class FilePickerCoverPicker implements CoverPicker {
  /// Creates the picker.
  const new();

  @override
  Future<Uint8List?> pickCover() async {
    final file = await FilePicker.pickFile(type: FileType.image);
    return await file?.readAsBytes();
  }
}
