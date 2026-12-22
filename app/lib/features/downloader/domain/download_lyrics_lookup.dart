import 'package:alloy/core/result.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';

/// Finds synced lyrics for a catalog track before it is downloaded.
abstract interface class DownloadLyricsLookup {
  /// Synced LRC text for [track], or `null` when none is available.
  Future<Result<String?>> syncedLyrics(DownloadTrack track);
}
