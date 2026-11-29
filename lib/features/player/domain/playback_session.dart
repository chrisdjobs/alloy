import 'package:alloy/features/player/domain/playback_state.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'playback_session.freezed.dart';

/// Playback state that survives an app restart.
///
/// Only what the player restores on launch: the queue, the current track
/// inside it, how far it had played, shuffle and repeat. Playing is not
/// stored, so the app opens paused on the restored track.
@freezed
abstract class PlaybackSession with _$PlaybackSession {
  /// Creates a session; the defaults are an empty, unshuffled queue.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory PlaybackSession({
    @Default(<String>[]) List<String> trackIds,
    int? queueIndex,
    @Default(0) int positionMs,
    @Default(false) bool shuffle,
    @Default(RepeatMode.off) RepeatMode repeatMode,
  }) = _PlaybackSession;
}
