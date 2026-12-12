import 'package:alloy/core/result.dart';
import 'package:alloy/features/share/domain/share_artifacts.dart';

/// Files one save wrote and where they landed.
final class ShareSavedFiles {
  /// Creates the result of a save.
  const new({this.video, this.image, this.audio});

  /// Location of the exported video, when the platform encoded one.
  final String? video;

  /// Location of the card image.
  final String? image;

  /// Location of the audio segment, when the share carried one.
  final String? audio;
}

/// Writes the exported share files where the listener can find them.
///
/// Android publishes into the public Downloads folder, visible to the gallery
/// and other apps; desktop platforms write into their Downloads folder. The
/// platform is picked in bootstrap.
abstract interface class ShareFileSaver {
  /// Saves [artifacts], either as one video or as the image and its audio.
  Future<Result<ShareSavedFiles>> save(ShareArtifacts artifacts);
}
