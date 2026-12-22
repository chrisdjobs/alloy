/// Why an audio download failed.
enum DownloadFailureKind {
  /// The audio could not be fetched, even after the retries.
  network,

  /// The server answered with something that is not playable audio, such as an
  /// HTML error page.
  notAudio,

  /// The file could not be written to the output folder.
  fileSystem,

  /// The request was rejected before starting, such as an empty audio URL.
  invalidInput,

  /// The listener cancelled the download before it finished.
  cancelled,

  /// Anything else.
  unknown,
}

/// A non-fatal problem reported by a download that still finished.
enum DownloadWarning {
  /// The cover could not be fetched, so the file has no front cover.
  coverSkipped,

  /// The lyrics were empty or not valid LRC, so none were embedded.
  lyricsSkipped,

  /// The file was saved, but its metadata could not be written.
  metadataFailed,
}

/// Outcome of an audio download.
final class DownloadResult {
  /// Creates a result.
  const new({
    required this.success,
    this.filePath,
    this.errorMessage,
    this.fileSizeBytes,
    this.failureKind,
    this.warnings = const [],
  });

  /// Whether a playable audio file was left at [filePath].
  final bool success;

  /// Location of the saved audio file, or null when nothing was saved.
  final String? filePath;

  /// Technical detail of the failure; null on success.
  final String? errorMessage;

  /// Size of the saved audio file in bytes; null when nothing was saved.
  final int? fileSizeBytes;

  /// Why the download failed; null on success.
  final DownloadFailureKind? failureKind;

  /// Non-fatal problems; the file is still saved when [success] is true.
  final List<DownloadWarning> warnings;
}
