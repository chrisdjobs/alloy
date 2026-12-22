import 'dart:typed_data';

import 'package:alloy/features/share/domain/share_audio_format.dart';

/// Files built for one share action.
///
/// Android encodes the card and its audio into one MP4 ([videoBytes]); the
/// other platforms keep the PNG ([imageBytes]) and the audio segment
/// ([audioBytes]) apart, which is what their save action already exported.
final class ShareArtifacts {
  /// Creates the artifacts of one share.
  const new({
    this.videoBytes,
    this.videoName,
    this.videoHasAudio = false,
    this.imageBytes,
    this.imageName,
    this.audioBytes,
    this.audioName,
    this.audioFormat,
  });

  /// Encoded MP4 of the static card, when the platform encodes video.
  final Uint8List? videoBytes;

  /// File name of [videoBytes].
  final String? videoName;

  /// Whether [videoBytes] carries the audio segment instead of silence.
  final bool videoHasAudio;

  /// Encoded PNG of the card, when the platform does not encode video.
  final Uint8List? imageBytes;

  /// File name of [imageBytes].
  final String? imageName;

  /// Encoded audio segment, when the share carries one.
  final Uint8List? audioBytes;

  /// File name of [audioBytes].
  final String? audioName;

  /// Container and MIME type of [audioBytes], when the share carries one.
  final ShareAudioFormat? audioFormat;

  /// Whether the share travels as one video.
  bool get hasVideo => videoBytes != null && videoName != null;

  /// Whether the share travels as an image.
  bool get hasImage => imageBytes != null && imageName != null;

  /// Whether the share carries the audio segment.
  ///
  /// A video keeps the audio inside it; the separate [audioBytes] only travel
  /// on platforms that save the image and the segment as two files.
  bool get hasAudio =>
      videoHasAudio || (audioBytes != null && audioName != null);
}
