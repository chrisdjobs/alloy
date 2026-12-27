import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:alloy/features/downloader/presentation/downloader_queue_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'downloader_state.freezed.dart';

/// Search results and download queue of the downloader screen.
@freezed
abstract class DownloaderState with _$DownloaderState {
  /// Creates the state.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory DownloaderState({
    @Default('') String query,
    @Default(AsyncData<DownloadSearchResults>(DownloadSearchResults()))
    AsyncValue<DownloadSearchResults> search,
    @Default(<DownloadQueueItem>[]) List<DownloadQueueItem> queue,
  }) = _DownloaderState;
}
