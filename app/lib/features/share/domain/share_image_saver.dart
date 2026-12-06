import 'dart:typed_data';

import 'package:alloy/core/result.dart';

/// Writes an exported share image where the listener can find it.
///
/// Android saves into the shared gallery; desktop platforms write into the
/// downloads folder. The platform is picked in bootstrap.
abstract interface class ShareImageSaver {
  /// Saves [bytes] as [name] and returns the folder it landed in.
  Future<Result<String>> save({required String name, required Uint8List bytes});
}
