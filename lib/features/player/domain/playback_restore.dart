import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/library_repository.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/domain/playback_engine.dart';
import 'package:alloy/features/player/domain/playback_session.dart';

/// Loads the saved [session] into [engine] without starting playback.
///
/// Startup runs it before the first frame so the mini-player already holds the
/// last track; an empty session, or one whose tracks no longer exist, is a
/// no-op. Only a queue the engine rejects is reported as an [Err].
Future<Result<void>> restorePlaybackSession({
  required PlaybackEngine engine,
  required PlaybackSession session,
  required TrackLookup library,
}) async {
  if (session.trackIds.isEmpty) return const Ok<void>(null);
  final tracks = await library.tracksByIds(session.trackIds);
  if (tracks.isEmpty) return const Ok<void>(null);
  final index = _restoredIndex(
    session.trackIds,
    tracks,
    session.queueIndex ?? 0,
  );

  final loaded = await engine.loadQueue(tracks, initialIndex: index);
  if (loaded.isErr) return loaded;
  await engine.setShuffle(session.shuffle);
  await engine.setRepeatMode(session.repeatMode);
  if (session.positionMs > 0) {
    await engine.seek(Duration(milliseconds: session.positionMs));
  }
  return const Ok<void>(null);
}

/// Index of the saved track in [tracks], skipping ids that no longer exist.
int _restoredIndex(List<String> ids, List<Track> tracks, int savedIndex) {
  final surviving = {for (final track in tracks) track.id};
  var index = 0;
  for (var i = 0; i < savedIndex && i < ids.length; i++) {
    if (surviving.contains(ids[i])) index++;
  }
  return index.clamp(0, tracks.length - 1);
}
