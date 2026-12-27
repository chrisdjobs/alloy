import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:alloy/features/downloader/presentation/downloader_queue_item.dart';
import 'package:alloy/models/download_result.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'downloader_state.freezed.dart';

/// Outcome of one track inside a download request.
final class DownloadOutcome {
  /// Creates the outcome of downloading [title].
  const new({
    required this.title,
    required this.result,
    this.track,
    this.subDirectory,
  });

  /// Title of the track that was downloaded.
  final String title;

  /// What the downloader reported for it.
  final DownloadResult result;

  /// Track that was downloaded; null when the outcome covers a request that
  /// failed before reaching any track.
  final DownloadTrack? track;

  /// Folder inside Alloy the track was saved in, such as an album folder;
  /// null for the root. A retry keeps the track in the same folder.
  final String? subDirectory;
}

/// Search results, download progress and outcomes of the downloader screen.
@freezed
abstract class DownloaderState with _$DownloaderState {
  /// Creates the state.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory DownloaderState({
    @Default('') String query,
    @Default(AsyncData<DownloadSearchResults>(DownloadSearchResults()))
    AsyncValue<DownloadSearchResults> search,
    @Default(false) bool downloading,
    @Default(0) int received,
    @Default(0) int total,
    @Default(0) int batchCompleted,
    @Default(0) int batchTotal,
    String? currentTitle,
    @Default(<DownloadOutcome>[]) List<DownloadOutcome> results,
    @Default(<DownloadQueueItem>[]) List<DownloadQueueItem> queue,
  }) = _DownloaderState;
}
