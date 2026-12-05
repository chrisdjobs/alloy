import 'package:alloy/features/library/domain/track.dart';

/// Plays the audio stretch chosen on the share screen so it can be heard
/// before sharing.
///
/// The preview borrows the player that already holds the track: the queue is
/// never replaced just to hear a clip.
abstract interface class SegmentPreview {
  /// Whether a preview is sounding right now.
  bool get playing;

  /// Emits whenever [playing] changes.
  Stream<bool> get playingStream;

  /// Plays [track] between [start] and [end].
  ///
  /// Returns false when [track] is not the one the player has loaded.
  Future<bool> play(
    Track track, {
    required Duration start,
    required Duration end,
  });

  /// Stops the preview and puts playback back where it was.
  Future<void> stop();
}
