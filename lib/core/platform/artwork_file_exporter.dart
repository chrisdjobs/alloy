import 'dart:typed_data';

/// Exposes encoded cover bytes as a file URI the OS media session can read.
///
/// Media notifications only accept file, content or network artwork URIs, so
/// covers have to be written to a file before the system can display them.
abstract interface class ArtworkFileExporter {
  /// Writes [bytes] under [key] and returns the resulting file URI.
  ///
  /// Throws when the bytes cannot be written; callers decide whether a
  /// missing cover should fail their operation.
  Future<Uri> export(String key, Uint8List bytes);
}
