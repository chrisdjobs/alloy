import 'dart:typed_data';

import 'package:alloy/core/result.dart';

/// Files one save wrote and where they landed.
final class ShareSavedFiles {
  /// Creates the result of a save.
  const new({required this.image, this.audio});

  /// Location of the card image.
  final String image;

  /// Location of the audio segment, when the share carried one.
  final String? audio;
}

/// Writes the exported share files where the listener can find them.
///
/// Android publishes into the public Downloads folder, visible to the gallery
/// and other apps; desktop platforms write into their Downloads folder. The
/// platform is picked in bootstrap.
abstract interface class ShareFileSaver {
  /// Saves the image and, when given, the audio segment.
  Future<Result<ShareSavedFiles>> save({
    required String imageName,
    required Uint8List imageBytes,
    String? audioName,
    Uint8List? audioBytes,
  });
}
