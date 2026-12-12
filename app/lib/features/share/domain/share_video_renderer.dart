import 'dart:typed_data';

/// Builds an MP4 that shows one card image while its audio segment plays.
///
/// The card is static: every frame of the video is the exported still, so the
/// listener gets a file a story or a feed accepts instead of a loose image and
/// a separate audio track.
abstract interface class ShareVideoRenderer {
  /// Whether the platform can encode the video.
  ///
  /// Android uses its hardware encoder. The other platforms keep the image and
  /// the audio segment apart and report false here.
  bool get supported;

  /// Encodes [imageBytes] (a PNG card) and [audioBytes] (an MP3 segment) into
  /// an MP4 of [duration], [width] by [height].
  ///
  /// Null or empty [audioBytes] produces a silent track, so a card shared
  /// without audio is still a playable video. [width] and [height] must be
  /// even, as the Android encoder works on whole chroma pairs.
  Future<Uint8List> renderMp4({
    required Uint8List imageBytes,
    required int width,
    required int height,
    required Duration duration,
    Uint8List? audioBytes,
  });
}
