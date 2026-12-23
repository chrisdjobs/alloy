import 'package:alloy/core/failure.dart';
import 'package:alloy/core/logger.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';

/// Combines the results of every catalog, keeping the best format per match.
///
/// Failures are skipped while at least one catalog answered; when every
/// catalog failed the first failure is returned. Albums rank by their best
/// format and tracks by their own format, so a native 320 kbps MP3 wins over
/// lossless and lossy alternatives for the same song across catalogs.
Result<DownloadSearchResults> mergeDownloadResults(
  List<Result<DownloadSearchResults>> results,
) {
  final albums = <String, ({DownloadAlbum album, int order})>{};
  final tracks = <String, ({DownloadTrack track, int order})>{};
  Failure? firstFailure;
  var successCount = 0;
  var order = 0;
  for (final result in results) {
    switch (result) {
      case Ok(:final value):
        successCount++;
        for (final album in value.albums) {
          final key = _dedupeKey([album.title, album.artist]);
          final existing = albums[key];
          if (existing == null) {
            albums[key] = (album: album, order: order++);
          } else if (_preferAlbum(album, existing.album)) {
            albums[key] = (album: album, order: existing.order);
          }
        }
        for (final track in value.tracks) {
          final key = _dedupeKey([track.title, track.artist]);
          final existing = tracks[key];
          if (existing == null) {
            tracks[key] = (track: track, order: order++);
          } else if (_preferTrack(track, existing.track)) {
            tracks[key] = (track: track, order: existing.order);
          }
        }
      case Err(:final failure):
        firstFailure ??= failure;
        Logger.debug(
          'A download catalog failed: ${failure.message ?? failure}',
        );
    }
  }
  if (successCount == 0) {
    return Err(
      firstFailure ??
          const Failure.io(message: 'No download catalog is available'),
    );
  }

  final orderedAlbums = albums.values.toList(growable: false)
    ..sort((a, b) {
      final byFormat = _albumRank(a.album).compareTo(_albumRank(b.album));
      if (byFormat != 0) return byFormat;
      return a.order.compareTo(b.order);
    });
  final orderedTracks = tracks.values.toList(growable: false)
    ..sort((a, b) {
      final byFormat = a.track.format.index.compareTo(b.track.format.index);
      if (byFormat != 0) return byFormat;
      return a.order.compareTo(b.order);
    });
  return Ok(
    DownloadSearchResults(
      albums: List.unmodifiable(
        orderedAlbums.take(_maxAlbums).map((entry) => entry.album),
      ),
      tracks: List.unmodifiable(
        orderedTracks.take(_maxTracks).map((entry) => entry.track),
      ),
    ),
  );
}

const _maxAlbums = 10;
const _maxTracks = 20;

int _albumRank(DownloadAlbum album) {
  return album.bestFormat?.index ?? DownloadAudioFormat.values.length;
}

bool _preferAlbum(DownloadAlbum candidate, DownloadAlbum current) {
  final candidateRank = _albumRank(candidate);
  final currentRank = _albumRank(current);
  if (candidateRank != currentRank) return candidateRank < currentRank;
  if (candidate.trackCount != current.trackCount) {
    return candidate.trackCount > current.trackCount;
  }
  return (candidate.totalSizeBytes ?? 0) > (current.totalSizeBytes ?? 0);
}

bool _preferTrack(DownloadTrack candidate, DownloadTrack current) {
  if (candidate.format.index != current.format.index) {
    return candidate.format.index < current.format.index;
  }
  return (candidate.sizeBytes ?? 0) > (current.sizeBytes ?? 0);
}

String _dedupeKey(List<String?> parts) {
  return parts
      .whereType<String>()
      .map(_normalize)
      .where((part) => part.isNotEmpty)
      .join('|');
}

String _normalize(String value) {
  final buffer = StringBuffer();
  for (final rune in value.toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_diacritics[char] ?? char);
  }
  return buffer.toString().replaceAll(RegExp('[^a-z0-9]+'), ' ').trim();
}

const Map<String, String> _diacritics = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'æ': 'ae',
  'ç': 'c',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ñ': 'n',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ø': 'o',
  'œ': 'oe',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ý': 'y',
  'ÿ': 'y',
  'ß': 'ss',
};
