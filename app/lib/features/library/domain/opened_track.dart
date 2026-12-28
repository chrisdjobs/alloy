import 'package:alloy/core/platform/local_audio_files.dart';
import 'package:alloy/features/library/domain/track.dart';

/// Source id given to audio files opened from another app ("Open with").
///
/// Opened tracks live only in the player queue: they are never written to the
/// library, so library actions and listening statistics skip them.
const openedSourceId = 'opened';

/// Whether [track] is a file opened from another app and not in the library.
bool isOpenedTrack(Track track) => track.sourceId == openedSourceId;

/// Whether [id] belongs to an opened track.
bool isOpenedTrackId(String id) => id.startsWith('$openedSourceId:');

/// Builds the playable track for a local file opened from another app.
///
/// `LocalMusicSource.resolveUri` turns `sourceItemId` into a file URI, so the
/// path plays like any library track. Artwork stays null: covers resolve
/// through the library database, which never stores opened files.
Track openedTrackFromTags(LocalAudioTags tags) {
  return Track(
    id: '$openedSourceId:${tags.path}',
    sourceId: openedSourceId,
    sourceItemId: tags.path,
    title: tags.title,
    artist: tags.artist,
    album: tags.album,
    albumArtist: tags.albumArtist,
    genre: tags.genre,
    year: tags.year,
    trackNumber: tags.trackNumber,
    trackTotal: tags.trackTotal,
    discNumber: tags.discNumber,
    durationMs: tags.durationMs,
    sampleRateHz: tags.sampleRateHz,
    bitrateKbps: tags.bitrateKbps,
    format: tags.format,
    fileSize: tags.fileSize,
    lyrics: tags.lyrics,
  );
}
