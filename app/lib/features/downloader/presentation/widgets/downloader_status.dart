import 'package:alloy/core/utils/byte_format.dart';
import 'package:alloy/features/downloader/presentation/downloader_state.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/models/download_result.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Progress of the running download: current track, position in the batch and
/// bytes received.
class DownloaderProgressPanel extends StatelessWidget {
  /// Creates the panel for [state].
  const new({required this.state, required this.onCancel, super.key});

  /// Downloader state with the live progress.
  final DownloaderState state;

  /// Cancels the running download and stops the batch.
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final total = state.total > 0
        ? formatBytes(state.total, locale: locale)
        : '—';
    final title = state.currentTitle;
    final batch = state.batchTotal > 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.md,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadii.card,
          border: Border.all(color: AppColors.outline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.trackTitle.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (batch) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        l10n.downloaderBatchCounter(
                          state.batchCompleted + 1,
                          state.batchTotal,
                        ),
                        style: AppTextStyles.trackArtist.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              if (title != null) const SizedBox(height: AppSpacing.sm),
              LinearProgressIndicator(
                value: state.total > 0 ? state.received / state.total : null,
                borderRadius: AppRadii.pill,
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.downloaderProgress(
                        formatBytes(state.received, locale: locale),
                        total,
                      ),
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  TextButton(onPressed: onCancel, child: Text(l10n.cancel)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Outcome of the last download request: saved files, failures and warnings.
class DownloaderResultCard extends StatelessWidget {
  /// Creates the card for [outcomes].
  const new({required this.outcomes, this.onRetry, super.key});

  /// One entry per track of the request.
  final List<DownloadOutcome> outcomes;

  /// Retries one failed track; null hides the retry buttons.
  final ValueChanged<DownloadOutcome>? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final single = outcomes.length == 1 ? outcomes.single : null;
    final successCount = outcomes
        .where((outcome) => outcome.result.success)
        .length;
    final allSucceeded = successCount == outcomes.length;
    final cancelled = outcomes.any(
      (outcome) => outcome.result.failureKind == DownloadFailureKind.cancelled,
    );
    final failed = outcomes.any(
      (outcome) =>
          !outcome.result.success &&
          outcome.result.failureKind != DownloadFailureKind.cancelled,
    );
    final color = allSucceeded
        ? AppColors.accent
        : cancelled && !failed
        ? AppColors.textSecondary
        : AppColors.error;
    final singleCancelled =
        single?.result.failureKind == DownloadFailureKind.cancelled;
    final title = single == null
        ? l10n.downloaderBatchResult(successCount, outcomes.length)
        : single.result.success
        ? l10n.downloaderSuccess
        : singleCancelled
        ? l10n.downloaderCancelled
        : l10n.downloaderFailed;
    final totalSize = outcomes.fold<int>(
      0,
      (sum, outcome) => sum + (outcome.result.fileSizeBytes ?? 0),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.md,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadii.card,
          border: Border.all(color: AppColors.outline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    allSucceeded
                        ? context.icons.check
                        : cancelled && !failed
                        ? context.icons.close
                        : context.icons.error,
                    color: color,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      title,
                      style: AppTextStyles.trackTitle.copyWith(color: color),
                    ),
                  ),
                ],
              ),
              if (single != null)
                ..._singleContent(context, l10n, locale, single)
              else
                ..._batchContent(context, l10n, locale, totalSize),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _singleContent(
    BuildContext context,
    AppLocalizations l10n,
    String locale,
    DownloadOutcome outcome,
  ) {
    final result = outcome.result;
    final path = result.filePath;
    final size = result.fileSizeBytes;

    final cancelled = result.failureKind == DownloadFailureKind.cancelled;

    return [
      if (!result.success && !cancelled) ...[
        const SizedBox(height: AppSpacing.sm),
        _failureRow(context, l10n, outcome),
      ],
      if (path != null) ...[
        const SizedBox(height: AppSpacing.sm),
        SelectableText(
          l10n.downloaderSavedTo(path),
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
      ],
      if (size != null) ...[
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.downloaderFileSize(formatBytes(size, locale: locale)),
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
      ],
      for (final warning in result.warnings) ...[
        const SizedBox(height: AppSpacing.sm),
        Text(
          _warningText(l10n, warning),
          style: AppTextStyles.body.copyWith(color: AppColors.accent),
        ),
      ],
    ];
  }

  List<Widget> _batchContent(
    BuildContext context,
    AppLocalizations l10n,
    String locale,
    int totalSize,
  ) {
    return [
      if (totalSize > 0) ...[
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.downloaderFileSize(formatBytes(totalSize, locale: locale)),
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
      ],
      for (final outcome in outcomes)
        if (!outcome.result.success) ...[
          const SizedBox(height: AppSpacing.md),
          if (outcome.title.isNotEmpty)
            Text(
              outcome.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.trackTitle.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          _failureRow(context, l10n, outcome),
        ],
    ];
  }

  /// Failure reason of [outcome] with its retry action when it can be retried.
  Widget _failureRow(
    BuildContext context,
    AppLocalizations l10n,
    DownloadOutcome outcome,
  ) {
    final onRetry = this.onRetry;
    final retryable =
        onRetry != null &&
        !outcome.result.success &&
        outcome.track != null &&
        outcome.result.failureKind != DownloadFailureKind.cancelled;
    return Row(
      children: [
        Expanded(
          child: Text(
            _failureText(l10n, outcome.result.failureKind),
            style: AppTextStyles.body,
          ),
        ),
        if (retryable)
          TextButton.icon(
            onPressed: () => onRetry(outcome),
            icon: Icon(context.icons.refresh, size: 18),
            label: Text(l10n.retry),
          ),
      ],
    );
  }
}

String _failureText(AppLocalizations l10n, DownloadFailureKind? kind) {
  return switch (kind) {
    DownloadFailureKind.network => l10n.downloaderErrorNetwork,
    DownloadFailureKind.notAudio => l10n.downloaderErrorNotAudio,
    DownloadFailureKind.fileSystem => l10n.downloaderErrorFileSystem,
    DownloadFailureKind.invalidInput => l10n.downloaderErrorInvalidInput,
    DownloadFailureKind.cancelled => l10n.downloaderErrorCancelled,
    DownloadFailureKind.unknown || null => l10n.downloaderErrorUnknown,
  };
}

String _warningText(AppLocalizations l10n, DownloadWarning warning) {
  return switch (warning) {
    DownloadWarning.coverSkipped => l10n.downloaderWarningCover,
    DownloadWarning.lyricsSkipped => l10n.downloaderWarningLyrics,
    DownloadWarning.metadataFailed => l10n.downloaderWarningMetadata,
  };
}
