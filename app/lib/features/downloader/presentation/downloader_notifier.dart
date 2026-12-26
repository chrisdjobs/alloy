import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/lossless_file_store.dart';
import 'package:alloy/core/platform/youtube_audio_downloader.dart';
import 'package:alloy/features/downloader/domain/download_catalog.dart';
import 'package:alloy/features/downloader/domain/download_lyrics_lookup.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:alloy/features/downloader/presentation/downloader_result_merger.dart';
import 'package:alloy/features/downloader/presentation/downloader_state.dart';
import 'package:alloy/lossless_downloader.dart';
import 'package:alloy/models/download_result.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'downloader_notifier.g.dart';

/// File operations behind the downloader; bootstrap overrides it with
/// `dart:io`.
final losslessFileStoreProvider = Provider<LosslessFileStore>((ref) {
  throw UnimplementedError(
    'losslessFileStoreProvider must be overridden during bootstrap',
  );
});

/// Folder the listener chose for audio downloads, as a path or a storage
/// access framework URI; null keeps the default Downloads/Alloy. Bootstrap
/// connects it to the stored setting.
final downloadFolderProvider = Provider<String?>((ref) => null);

/// Runs yt-dlp for YouTube Music links; bootstrap overrides it with the
/// platform backend (Android channel or the Linux `yt-dlp` binary).
final youtubeAudioDownloaderProvider = Provider<YoutubeAudioDownloader>(
  (ref) => const UnsupportedYoutubeAudioDownloader(),
);

/// Downloads and tags lossless, 320 kbps MP3 or YouTube Music M4A files.
final losslessDownloaderProvider = Provider<LosslessDownloader>((ref) {
  return LosslessDownloader(
    files: ref.watch(losslessFileStoreProvider),
    youtubeDownloader: ref.watch(youtubeAudioDownloaderProvider),
  );
});

/// Catalogs searched in parallel; bootstrap overrides it with the real sources.
final downloadCatalogsProvider = Provider<List<DownloadCatalog>>((ref) {
  throw UnimplementedError(
    'downloadCatalogsProvider must be overridden during bootstrap',
  );
});

/// Finds synced lyrics before a download; bootstrap overrides it with LRCLIB.
final downloadLyricsLookupProvider = Provider<DownloadLyricsLookup>((ref) {
  throw UnimplementedError(
    'downloadLyricsLookupProvider must be overridden during bootstrap',
  );
});

const _cancelledResult = DownloadResult(
  success: false,
  failureKind: DownloadFailureKind.cancelled,
);

/// Searches the catalog and runs track and album downloads from the downloader
/// screen.
@Riverpod(keepAlive: true)
class DownloaderNotifier extends _$DownloaderNotifier {
  var _searchGeneration = 0;
  CancelToken? _cancelToken;
  bool _cancelRequested = false;

  @override
  DownloaderState build() => const DownloaderState();

  /// Searches the catalog for [query] and publishes the matches.
  ///
  /// An empty query clears the results. Responses from superseded searches are
  /// dropped, so fast typing never shows an older result set.
  Future<void> search(String query) async {
    final trimmed = query.trim();
    if (trimmed == state.query && state.search.isLoading) return;
    final generation = ++_searchGeneration;
    if (trimmed.isEmpty) {
      state = state.copyWith(
        query: '',
        search: const AsyncData<DownloadSearchResults>(DownloadSearchResults()),
      );
      return;
    }
    state = state.copyWith(
      query: trimmed,
      search: const AsyncLoading<DownloadSearchResults>(),
    );
    final catalogs = ref.read(downloadCatalogsProvider);
    final results = await Future.wait([
      for (final catalog in catalogs) catalog.search(trimmed),
    ]);
    if (generation != _searchGeneration) return;
    final result = mergeDownloadResults(results);
    state = state.copyWith(
      search: result.fold(
        onOk: AsyncData.new,
        onErr: (failure) => AsyncError<DownloadSearchResults>(
          failure,
          failure.stackTrace ?? StackTrace.current,
        ),
      ),
    );
  }

  /// Cancels the running download and stops the rest of the batch.
  void cancelDownload() {
    if (!state.downloading) return;
    _cancelRequested = true;
    final token = _cancelToken;
    if (token != null && !token.isCancelled) {
      token.cancel('Cancelled by the listener');
    }
  }

  /// Downloads [track] with its tags, cover and synced lyrics.
  Future<void> downloadTrack(DownloadTrack track) {
    return _downloadTracks([track]);
  }

  /// Downloads every track of [album] in order into its `Artist - Album`
  /// folder.
  Future<void> downloadAlbum(DownloadAlbum album) {
    return _downloadTracks(album.tracks, subDirectory: _albumFolder(album));
  }

  /// Downloads again the track of a failed [outcome] and replaces its result,
  /// keeping the rest of the batch.
  Future<void> retryTrack(DownloadOutcome outcome) {
    final track = outcome.track;
    if (track == null) return Future<void>.value();
    return _downloadTracks(
      [track],
      subDirectory: outcome.subDirectory,
      replacing: outcome,
    );
  }

  Future<void> _downloadTracks(
    List<DownloadTrack> tracks, {
    String? subDirectory,
    DownloadOutcome? replacing,
  }) async {
    if (state.downloading || tracks.isEmpty) return;
    final cancelToken = CancelToken();
    _cancelToken = cancelToken;
    _cancelRequested = false;
    final downloadFolder = ref.read(downloadFolderProvider);
    state = state.copyWith(
      downloading: true,
      received: 0,
      total: 0,
      batchCompleted: 0,
      batchTotal: tracks.length,
      currentTitle: tracks.first.title,
      results: replacing == null ? const <DownloadOutcome>[] : state.results,
    );

    final String stagingDirectory;
    try {
      stagingDirectory = await ref
          .read(losslessFileStoreProvider)
          .stagingDirectory();
    } on Exception catch (error, stackTrace) {
      _cancelToken = null;
      _cancelRequested = false;
      Logger.error(
        'Could not prepare the downloads folder',
        error: error,
        stackTrace: stackTrace,
      );
      final failure = DownloadOutcome(
        title: tracks.length == 1 ? tracks.first.title : '',
        result: DownloadResult(
          success: false,
          errorMessage: 'Could not prepare the downloads folder: $error',
          failureKind: DownloadFailureKind.fileSystem,
        ),
        track: tracks.length == 1 ? tracks.first : null,
        subDirectory: subDirectory,
      );
      state = state.copyWith(
        downloading: false,
        currentTitle: null,
        results: _resultsAfter([failure], replacing),
      );
      return;
    }

    final downloader = ref.read(losslessDownloaderProvider);
    final lyricsLookup = ref.read(downloadLyricsLookupProvider);
    final outcomes = <DownloadOutcome>[];
    for (var index = 0; index < tracks.length; index++) {
      final track = tracks[index];
      if (_cancelRequested || cancelToken.isCancelled) {
        outcomes.add(
          DownloadOutcome(
            title: track.title,
            result: _cancelledResult,
            track: track,
            subDirectory: subDirectory,
          ),
        );
        break;
      }
      state = state.copyWith(currentTitle: track.title, received: 0, total: 0);
      final lyrics = await _lyricsFor(lyricsLookup, track);
      if (_cancelRequested || cancelToken.isCancelled) {
        outcomes.add(
          DownloadOutcome(
            title: track.title,
            result: _cancelledResult,
            track: track,
            subDirectory: subDirectory,
          ),
        );
        break;
      }
      var lastReported = 0;
      final result = await downloader.downloadAndTag(
        audioUrl: track.audioUrl,
        format: track.format,
        coverUrl: track.coverUrl ?? '',
        lrcContent: lyrics,
        tags: track.toTags(),
        stagingDirectory: stagingDirectory,
        downloadFolder: downloadFolder,
        publishSubDirectory: subDirectory,
        cancelToken: cancelToken,
        onProgress: (received, total) {
          // One rebuild per percent keeps a long download from flooding the
          // screen with frames.
          final step = total > 0 ? total ~/ 100 : 1 << 16;
          if (received < total && received - lastReported < step) return;
          lastReported = received;
          state = state.copyWith(received: received, total: total);
        },
      );
      outcomes.add(
        DownloadOutcome(
          title: track.title,
          result: result,
          track: track,
          subDirectory: subDirectory,
        ),
      );
      if (result.failureKind == DownloadFailureKind.cancelled) break;
      state = state.copyWith(batchCompleted: index + 1);
    }
    _cancelToken = null;
    _cancelRequested = false;
    state = state.copyWith(
      downloading: false,
      currentTitle: null,
      received: 0,
      total: 0,
      results: _resultsAfter(outcomes, replacing),
    );
  }

  /// Results after a request: a retry swaps its outcome in place and keeps
  /// the rest of the batch.
  List<DownloadOutcome> _resultsAfter(
    List<DownloadOutcome> outcomes,
    DownloadOutcome? replacing,
  ) {
    if (replacing == null) return List.unmodifiable(outcomes);
    final current = state.results;
    final index = current.indexOf(replacing);
    if (index < 0) return List.unmodifiable([...current, ...outcomes]);
    return List.unmodifiable([
      for (var i = 0; i < current.length; i++)
        if (i == index) outcomes.first else current[i],
    ]);
  }

  Future<String> _lyricsFor(
    DownloadLyricsLookup lookup,
    DownloadTrack track,
  ) async {
    try {
      final result = await lookup.syncedLyrics(track);
      final failure = result.failureOrNull;
      if (failure != null) {
        Logger.warning(
          'Could not fetch lyrics for "${track.title}": ${failure.message}',
        );
      }
      return result.valueOrNull ?? '';
    } on Object catch (error) {
      Logger.warning('Could not fetch lyrics for "${track.title}": $error');
      return '';
    }
  }
}

/// Folder inside Alloy for [album], in the form `Artist - Album`.
String _albumFolder(DownloadAlbum album) {
  final artist = _folderName(album.artist) ?? 'Unknown Artist';
  final title = _folderName(album.title) ?? 'Unknown Album';
  final folder = '$artist - $title';
  return folder.length > 120 ? folder.substring(0, 120).trim() : folder;
}

/// [value] made safe as a folder name on every host; null when empty.
String? _folderName(String? value) {
  final cleaned = (value ?? '')
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return cleaned.isEmpty ? null : cleaned;
}
