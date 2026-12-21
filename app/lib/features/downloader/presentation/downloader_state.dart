import 'package:alloy/models/download_result.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'downloader_state.freezed.dart';

/// Progress and outcome of the downloader screen.
@freezed
abstract class DownloaderState with _$DownloaderState {
  /// Creates the state.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory DownloaderState({
    @Default(false) bool downloading,
    @Default(0) int received,
    @Default(0) int total,
    DownloadResult? result,
  }) = _DownloaderState;
}
