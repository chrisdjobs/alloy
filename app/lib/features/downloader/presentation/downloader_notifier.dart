import 'package:alloy/core/platform/lossless_file_store.dart';
import 'package:alloy/features/downloader/presentation/downloader_state.dart';
import 'package:alloy/lossless_downloader.dart';
import 'package:alloy/models/download_result.dart';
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

/// Downloads and tags FLAC files.
final losslessDownloaderProvider = Provider<LosslessDownloader>((ref) {
  return LosslessDownloader(files: ref.watch(losslessFileStoreProvider));
});

/// Runs the download started from the downloader screen and exposes its
/// progress and result.
@Riverpod(keepAlive: true)
class DownloaderNotifier extends _$DownloaderNotifier {
  @override
  DownloaderState build() => const DownloaderState();

  /// Downloads the audio at [audioUrl], embeds [tags], the cover at
  /// [coverUrl] and [lrcContent], and saves the FLAC in the platform's
  /// default output folder.
  Future<void> download({
    required String audioUrl,
    required String coverUrl,
    required String lrcContent,
    required Map<String, String> tags,
  }) async {
    if (state.downloading) return;
    state = const DownloaderState(downloading: true);
    final store = ref.read(losslessFileStoreProvider);
    final String directory;
    try {
      directory = await store.defaultOutputDirectory();
    } on Exception catch (error) {
      state = DownloaderState(
        result: DownloadResult(
          success: false,
          errorMessage: 'Could not resolve the output folder: $error',
          failureKind: DownloadFailureKind.fileSystem,
        ),
      );
      return;
    }

    var lastReported = 0;
    final result = await ref
        .read(losslessDownloaderProvider)
        .downloadAndTag(
          audioUrl: audioUrl,
          coverUrl: coverUrl,
          lrcContent: lrcContent,
          tags: tags,
          outputDirectory: directory,
          onProgress: (received, total) {
            // One rebuild per percent keeps a long download from flooding the
            // screen with frames.
            final step = total > 0 ? total ~/ 100 : 1 << 16;
            if (received < total && received - lastReported < step) return;
            lastReported = received;
            state = state.copyWith(received: received, total: total);
          },
        );
    state = DownloaderState(result: result);
  }
}
