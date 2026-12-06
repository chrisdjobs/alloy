import 'dart:io';
import 'dart:typed_data';

import 'package:alloy/core/platform/local_file_reader.dart';

/// [LocalFileReader] backed by `dart:io`.
final class DartIoLocalFileReader implements LocalFileReader {
  /// Creates the reader.
  const new();

  @override
  Future<Uint8List?> readBytes(String path) async {
    try {
      return await File(path).readAsBytes();
    } on Exception {
      return null;
    }
  }
}
