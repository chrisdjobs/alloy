import 'package:alloy/features/library/domain/track.dart';

/// Plays the audio stretch chosen on the share screen so it can be heard
/// before sharing.
///
/// The preview uses the live player. When it holds another track, the shared
/// one is loaded for the clip and the previous queue comes back afterwards.
abstract interface class SegmentPreview {
  /// Whether a preview is sounding right now.
  bool get playing;

  /// Emits whenever [playing] changes.
  Stream<bool> get playingStream;

  /// Emits the position of the clip while it sounds, about every 200 ms.
  Stream<Duration> get positionStream;

  /// Plays [track] between [start] and [end].
  ///
  /// Returns false when the track cannot be loaded or seeked.
  Future<bool> play(
    Track track, {
    required Duration start,
    required Duration end,
  });

  /// Stops the preview and puts playback back where it was.
  Future<void> stop();
}
