import 'dart:typed_data';

import 'package:alloy/features/share/domain/share_audio_format.dart';

/// Builds an MP4 that shows the share card while its audio segment plays.
///
/// The card can move: [renderMp4] asks for one raw frame at a time, so the
/// caller can paint the lyric line that is sounding at that moment instead of
/// repeating a still image.
abstract interface class ShareVideoRenderer {
  /// Whether the platform can encode the video.
  ///
  /// Android uses its hardware encoder. The other platforms keep the image and
  /// the audio segment apart and report false here.
  bool get supported;

  /// Encodes the frames of [frame] and [audioBytes] (an encoded audio segment
  /// in [audioFormat] form) into an MP4 of [duration], [width] by [height].
  ///
  /// [frame] is called once per video frame with the time from the start of
  /// the video and must return raw RGBA of exactly [width] by [height]
  /// pixels. Null or empty [audioBytes] produces a silent track, so a card
  /// shared without audio is still a playable video; [audioFormat] tells the
  /// container of [audioBytes] and defaults to MP3 when it is missing. [width]
  /// and [height] must be even, as the Android encoder works on whole chroma
  /// pairs.
  Future<Uint8List> renderMp4({
    required Future<Uint8List> Function(Duration time) frame,
    required int width,
    required int height,
    required Duration duration,
    Uint8List? audioBytes,
    ShareAudioFormat? audioFormat,
  });
}
