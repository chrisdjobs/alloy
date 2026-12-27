import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/models/download_result.dart';

/// Short plain reason of a failed download, shown under its queue row.
String downloaderFailureText(AppLocalizations l10n, DownloadFailureKind? kind) {
  return switch (kind) {
    DownloadFailureKind.network => l10n.downloaderErrorNetwork,
    DownloadFailureKind.notAudio => l10n.downloaderErrorNotAudio,
    DownloadFailureKind.fileSystem => l10n.downloaderErrorFileSystem,
    DownloadFailureKind.invalidInput => l10n.downloaderErrorInvalidInput,
    DownloadFailureKind.cancelled => l10n.downloaderErrorCancelled,
    DownloadFailureKind.unknown || null => l10n.downloaderErrorUnknown,
  };
}

/// Short plain text of a non-fatal download warning.
String downloaderWarningText(AppLocalizations l10n, DownloadWarning warning) {
  return switch (warning) {
    DownloadWarning.coverSkipped => l10n.downloaderWarningCover,
    DownloadWarning.lyricsSkipped => l10n.downloaderWarningLyrics,
    DownloadWarning.metadataFailed => l10n.downloaderWarningMetadata,
  };
}
