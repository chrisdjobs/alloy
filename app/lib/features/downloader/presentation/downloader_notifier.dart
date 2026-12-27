import 'dart:async';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/lossless_file_store.dart';
import 'package:alloy/core/platform/youtube_audio_downloader.dart';
import 'package:alloy/features/downloader/domain/download_catalog.dart';
import 'package:alloy/features/downloader/domain/download_lyrics_lookup.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:alloy/features/downloader/presentation/downloader_queue_item.dart';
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

/// Searches the catalog and runs the download queue from the downloader
/// screen.
@Riverpod(keepAlive: true)
class DownloaderNotifier extends _$DownloaderNotifier {
  var _searchGeneration = 0;
  var _nextJobId = 0;
  bool _pumping = false;
  int? _activeJobId;
  CancelToken? _activeCancelToken;
  bool _cancelActive = false;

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

  /// Queues [track] and starts the queue when it is idle.
  void enqueueTrack(DownloadTrack track) {
    _enqueue([_queueItem(track)]);
  }

  /// Queues every track of [album] in order into its `Artist - Album` folder.
  void enqueueAlbum(DownloadAlbum album) {
    final subDirectory = _albumFolder(album);
    _enqueue([
      for (final track in album.tracks)
        _queueItem(track, subDirectory: subDirectory),
    ]);
  }

  /// Queues a failed or cancelled [id] again, keeping its place and folder.
  void retryJob(int id) {
    final item = _itemById(id);
    if (item == null) return;
    if (item.status != DownloadQueueStatus.failed &&
        item.status != DownloadQueueStatus.cancelled) {
      return;
    }
    _setItem(
      id,
      (current) => current.copyWith(
        status: DownloadQueueStatus.queued,
        received: 0,
        total: 0,
        result: null,
      ),
    );
    unawaited(_pump());
  }

  /// Cancels [id]: a queued item leaves the queue, a downloading one stops and
  /// stays cancelled so it can be retried.
  void cancelJob(int id) {
    final item = _itemById(id);
    if (item == null) return;
    switch (item.status) {
      case DownloadQueueStatus.queued:
        state = state.copyWith(
          queue: List.unmodifiable([
            for (final queued in state.queue)
              if (queued.id != id) queued,
          ]),
        );
      case DownloadQueueStatus.downloading:
        if (_activeJobId != id) return;
        _cancelActive = true;
        final token = _activeCancelToken;
        if (token != null && !token.isCancelled) {
          token.cancel('Cancelled by the listener');
        }
      case DownloadQueueStatus.succeeded ||
          DownloadQueueStatus.failed ||
          DownloadQueueStatus.cancelled:
        return;
    }
  }

  /// Adds the tracks that are not already active to the queue.
  ///
  /// A track that already finished is queued again in its existing row, so
  /// repeating a download does not list the same song twice.
  void _enqueue(List<DownloadQueueItem> items) {
    if (items.isEmpty) return;
    final queue = List<DownloadQueueItem>.of(state.queue);
    var changed = false;
    for (final candidate in items) {
      final index = queue.indexWhere(
        (item) => item.track.id == candidate.track.id,
      );
      if (index < 0) {
        queue.add(candidate);
        changed = true;
        continue;
      }
      final existing = queue[index];
      if (_isActive(existing)) continue;
      queue[index] = existing.copyWith(
        track: candidate.track,
        subDirectory: candidate.subDirectory,
        status: DownloadQueueStatus.queued,
        received: 0,
        total: 0,
        result: null,
      );
      changed = true;
    }
    if (!changed) return;
    state = state.copyWith(queue: List.unmodifiable(queue));
    unawaited(_pump());
  }

  /// Downloads queued tracks one at a time until the queue runs dry.
  Future<void> _pump() async {
    if (_pumping) return;
    _pumping = true;
    try {
      while (true) {
        final index = state.queue.indexWhere(
          (item) => item.status == DownloadQueueStatus.queued,
        );
        if (index < 0) return;
        await _runJob(state.queue[index]);
      }
    } finally {
      _pumping = false;
    }
  }

  Future<void> _runJob(DownloadQueueItem item) async {
    final cancelToken = CancelToken();
    _activeJobId = item.id;
    _activeCancelToken = cancelToken;
    _cancelActive = false;
    _setItem(
      item.id,
      (current) => current.copyWith(
        status: DownloadQueueStatus.downloading,
        received: 0,
        total: 0,
        result: null,
      ),
    );
    final downloader = ref.read(losslessDownloaderProvider);
    final lyricsLookup = ref.read(downloadLyricsLookupProvider);
    final downloadFolder = ref.read(downloadFolderProvider);

    try {
      final String stagingDirectory;
      try {
        stagingDirectory = await ref
            .read(losslessFileStoreProvider)
            .stagingDirectory();
      } on Exception catch (error, stackTrace) {
        Logger.error(
          'Could not prepare the downloads folder',
          error: error,
          stackTrace: stackTrace,
        );
        _finish(
          item.id,
          DownloadResult(
            success: false,
            errorMessage: 'Could not prepare the downloads folder: $error',
            failureKind: DownloadFailureKind.fileSystem,
          ),
        );
        return;
      }
      if (_isCancelled(cancelToken)) {
        _finish(item.id, _cancelledResult);
        return;
      }
      final lyrics = await _lyricsFor(lyricsLookup, item.track);
      if (_isCancelled(cancelToken)) {
        _finish(item.id, _cancelledResult);
        return;
      }
      var lastReported = 0;
      final result = await downloader.downloadAndTag(
        audioUrl: item.track.audioUrl,
        format: item.track.format,
        coverUrl: item.track.coverUrl ?? '',
        lrcContent: lyrics,
        tags: item.track.toTags(),
        stagingDirectory: stagingDirectory,
        downloadFolder: downloadFolder,
        publishSubDirectory: item.subDirectory,
        cancelToken: cancelToken,
        onProgress: (received, total) {
          // One rebuild per percent keeps a long download from flooding the
          // screen with frames.
          final step = total > 0 ? total ~/ 100 : 1 << 16;
          if (received < total && received - lastReported < step) return;
          lastReported = received;
          _setItem(
            item.id,
            (current) => current.copyWith(received: received, total: total),
          );
        },
      );
      _finish(item.id, result);
    } finally {
      if (_activeJobId == item.id) {
        _activeJobId = null;
        _activeCancelToken = null;
        _cancelActive = false;
      }
    }
  }

  bool _isCancelled(CancelToken token) => _cancelActive || token.isCancelled;

  DownloadQueueItem? _itemById(int id) {
    for (final item in state.queue) {
      if (item.id == id) return item;
    }
    return null;
  }

  DownloadQueueItem _queueItem(DownloadTrack track, {String? subDirectory}) {
    return DownloadQueueItem(
      id: _nextJobId++,
      track: track,
      subDirectory: subDirectory,
    );
  }

  void _setItem(
    int id,
    DownloadQueueItem Function(DownloadQueueItem current) change,
  ) {
    final index = state.queue.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final queue = List<DownloadQueueItem>.of(state.queue);
    queue[index] = change(queue[index]);
    state = state.copyWith(queue: List.unmodifiable(queue));
  }

  void _finish(int id, DownloadResult result) {
    final status = result.success
        ? DownloadQueueStatus.succeeded
        : result.failureKind == DownloadFailureKind.cancelled
        ? DownloadQueueStatus.cancelled
        : DownloadQueueStatus.failed;
    _setItem(id, (current) => current.copyWith(status: status, result: result));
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

bool _isActive(DownloadQueueItem item) {
  return item.status == DownloadQueueStatus.queued ||
      item.status == DownloadQueueStatus.downloading;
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
