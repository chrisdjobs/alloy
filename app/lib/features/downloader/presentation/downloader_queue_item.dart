import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:alloy/models/download_result.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'downloader_queue_item.freezed.dart';

/// Lifecycle of one track in the download queue.
enum DownloadQueueStatus {
  /// Waiting for its turn.
  queued,

  /// Currently downloading.
  downloading,

  /// Saved to the downloads folder.
  succeeded,

  /// Failed before saving a playable file.
  failed,

  /// Cancelled by the listener.
  cancelled,
}

/// One track of the download queue.
@freezed
abstract class DownloadQueueItem with _$DownloadQueueItem {
  /// Creates a queue item.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory DownloadQueueItem({
    /// Identity of the item inside the session; unique across the queue.
    required int id,

    /// Track to download with its tags, cover and lyrics.
    required DownloadTrack track,

    /// Folder inside Alloy the file lands in, such as an album folder; null
    /// for the root. A retry keeps the track in the same folder.
    String? subDirectory,

    /// Where the item is in its lifecycle.
    @Default(DownloadQueueStatus.queued) DownloadQueueStatus status,

    /// Bytes received for the audio stream so far.
    @Default(0) int received,

    /// Size of the audio stream in bytes, or 0 while unknown.
    @Default(0) int total,

    /// Outcome of the download; null until the item finishes.
    DownloadResult? result,
  }) = _DownloadQueueItem;
}

/// Status queries shared by the queue widgets.
extension DownloadQueueItemStatus on DownloadQueueItem {
  /// Whether the item is waiting for its turn or downloading.
  bool get isActive =>
      status == DownloadQueueStatus.queued ||
      status == DownloadQueueStatus.downloading;
}
