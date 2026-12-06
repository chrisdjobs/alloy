import 'package:alloy/features/library/domain/track.dart';

/// How long a track stays "new" in the Discover deck.
const Duration discoverNewWindow = Duration(days: 30);

/// How long a track must go without a play to be "forgotten".
const Duration discoverForgottenWindow = Duration(days: 182);

/// Age of the tracks that deserve a second chance.
const Duration discoverSecondGoAge = Duration(days: 60);

/// Half width of the window around [discoverSecondGoAge].
const Duration discoverSecondGoSpread = Duration(days: 15);

/// Length of the preview played for every card.
///
/// The preview is centered on the track, so neither the intro nor the outro
/// plays and only its most representative part is heard.
const Duration discoverPreviewLength = Duration(seconds: 30);

/// How the deck is filtered before dealing.
enum DiscoverFilter {
  /// Tracks added in the last [discoverNewWindow].
  newTracks,

  /// Tracks without a counted play in the last [discoverForgottenWindow].
  forgotten,

  /// Tracks abandoned around [discoverSecondGoAge] ago.
  secondGo,
}

/// Ids of the tracks added in the last [discoverNewWindow].
Set<String> newTrackIds(List<Track> tracks, {DateTime? now}) {
  final from = (now ?? DateTime.now()).subtract(discoverNewWindow);
  return {
    for (final track in tracks)
      if (track.dateAdded case final added? when !added.isBefore(from))
        track.id,
  };
}

/// Ids of the tracks with no counted play in the last
/// [discoverForgottenWindow].
///
/// A track that was never played counts as forgotten too: it has no play in
/// the window either.
Set<String> forgottenTrackIds(List<Track> tracks, Set<String> playedIds) {
  return {
    for (final track in tracks)
      if (!playedIds.contains(track.id)) track.id,
  };
}

/// Window of skips that turns a track into a second-go candidate.
({DateTime from, DateTime to}) secondGoWindow({DateTime? now}) {
  final center = (now ?? DateTime.now()).subtract(discoverSecondGoAge);
  return (
    from: center.subtract(discoverSecondGoSpread),
    to: center.add(discoverSecondGoSpread),
  );
}

/// Position where the [discoverPreviewLength] preview of a track starts.
///
/// The preview is centered on the track, so the intro and the outro stay out.
/// A track shorter than the preview, or without a known length, starts at zero.
Duration discoverPreviewStart(Duration? duration) {
  if (duration == null || duration <= discoverPreviewLength) {
    return Duration.zero;
  }
  final start = duration ~/ 2 - discoverPreviewLength ~/ 2;
  final latest = duration - discoverPreviewLength;
  return start > latest ? latest : start;
}

/// Length of the preview actually played for a track.
///
/// A track shorter than [discoverPreviewLength] previews all of it, so the
/// card never promises more than the track can play.
Duration discoverPreviewEnd(Duration? duration) {
  if (duration == null || duration >= discoverPreviewLength) {
    return discoverPreviewLength;
  }
  return duration;
}
