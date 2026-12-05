import 'dart:typed_data';

/// Reads the whole content of a local file for features that transform it.
///
/// Kept separate from `LocalAudioFiles`, which owns scanning and tags: a
/// share or export path only needs the bytes and never lists a folder.
abstract interface class LocalFileReader {
  /// Contents of the file at [path], or `null` when it cannot be read.
  Future<Uint8List?> readBytes(String path);
}
