import 'package:alloy/core/utils/byte_format.dart';
import 'package:alloy/features/downloader/presentation/downloader_notifier.dart';
import 'package:alloy/features/downloader/presentation/downloader_queue_item.dart';
import 'package:alloy/features/downloader/presentation/widgets/downloader_cover.dart';
import 'package:alloy/features/downloader/presentation/widgets/downloader_status_text.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Share of the screen height the queue sheet may cover.
const double _sheetHeightFactor = 0.85;

/// Shows the download queue with live progress and per-item actions.
Future<void> showDownloaderQueueSheet(
  BuildContext context, {
  required ValueChanged<int> onRetry,
  required ValueChanged<int> onCancel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (context) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * _sheetHeightFactor,
      ),
      child: DownloaderQueueSheet(onRetry: onRetry, onCancel: onCancel),
    ),
  );
}

/// Sheet with every track of the download queue and its actions.
///
/// Reads the queue from the provider so progress, statuses and retries repaint
/// while the sheet stays open.
class DownloaderQueueSheet extends ConsumerWidget {
  /// Creates the sheet.
  const new({required this.onRetry, required this.onCancel, super.key});

  /// Queues a failed or cancelled item again.
  final ValueChanged<int> onRetry;

  /// Cancels a queued or downloading item.
  final ValueChanged<int> onCancel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final queue = ref.watch(downloaderProvider.select((state) => state.queue));

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.md,
          bottom: AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: AppSizing.sheetHandleWidth,
                height: AppSizing.sheetHandleHeight,
                decoration: const BoxDecoration(
                  color: AppColors.outline,
                  borderRadius: AppRadii.pill,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: Text(
                l10n.downloaderQueueTitle,
                style: AppTextStyles.title,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (queue.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                  vertical: AppSpacing.xl,
                ),
                child: Text(
                  l10n.downloaderQueueEmpty,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  itemCount: queue.length,
                  itemBuilder: (context, index) {
                    final item = queue[index];
                    return _QueueRow(
                      item: item,
                      onRetry: () => onRetry(item.id),
                      onCancel: () => onCancel(item.id),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QueueRow extends StatelessWidget {
  const new({
    required this.item,
    required this.onRetry,
    required this.onCancel,
  });

  final DownloadQueueItem item;
  final VoidCallback onRetry;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final track = item.track;
    final subtitle = [
      if (track.artist?.trim().isNotEmpty ?? false) track.artist!,
      if (track.album?.trim().isNotEmpty ?? false) track.album!,
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DownloaderCover(url: track.coverUrl),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.trackTitle.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.trackArtist.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ..._progress(l10n, locale),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _trailing(context, l10n),
            ],
          ),
          ..._details(l10n, locale),
        ],
      ),
    );
  }

  List<Widget> _progress(AppLocalizations l10n, String locale) {
    if (item.status != DownloadQueueStatus.downloading) return const [];
    final total = item.total > 0
        ? formatBytes(item.total, locale: locale)
        : '—';
    return [
      const SizedBox(height: AppSpacing.xs),
      LinearProgressIndicator(
        value: item.total > 0 ? item.received / item.total : null,
        borderRadius: AppRadii.pill,
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        l10n.downloaderProgress(
          formatBytes(item.received, locale: locale),
          total,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.trackArtist.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
    ];
  }

  Widget _trailing(BuildContext context, AppLocalizations l10n) {
    return switch (item.status) {
      DownloadQueueStatus.queued => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.downloaderQueueQueued,
            style: AppTextStyles.trackArtist.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          _cancelButton(context, l10n),
        ],
      ),
      DownloadQueueStatus.downloading => _cancelButton(context, l10n),
      DownloadQueueStatus.succeeded => Icon(
        context.icons.check,
        size: AppSpacing.lg,
        color: AppColors.accent,
      ),
      DownloadQueueStatus.failed ||
      DownloadQueueStatus.cancelled => _RetryButton(onPressed: onRetry),
    };
  }

  Widget _cancelButton(BuildContext context, AppLocalizations l10n) {
    return IconButton(
      onPressed: onCancel,
      tooltip: l10n.cancel,
      visualDensity: VisualDensity.compact,
      iconSize: AppSpacing.lg,
      icon: Icon(context.icons.close, color: AppColors.textSecondary),
    );
  }

  List<Widget> _details(AppLocalizations l10n, String locale) {
    final result = item.result;
    return switch (item.status) {
      DownloadQueueStatus.failed => [
        const SizedBox(height: AppSpacing.xs),
        Text(
          downloaderFailureText(l10n, result?.failureKind),
          style: AppTextStyles.trackArtist.copyWith(color: AppColors.error),
        ),
      ],
      DownloadQueueStatus.cancelled => [
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.downloaderQueueCancelled,
          style: AppTextStyles.trackArtist.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
      DownloadQueueStatus.succeeded when result != null => [
        for (final warning in result.warnings) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            downloaderWarningText(l10n, warning),
            style: AppTextStyles.trackArtist.copyWith(color: AppColors.accent),
          ),
        ],
        if (result.fileSizeBytes case final size?) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.downloaderFileSize(formatBytes(size, locale: locale)),
            style: AppTextStyles.label.copyWith(color: AppColors.textMuted),
          ),
        ],
        if (result.filePath case final path?) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.downloaderSavedTo(path),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.label.copyWith(color: AppColors.textMuted),
          ),
        ],
      ],
      DownloadQueueStatus.queued ||
      DownloadQueueStatus.downloading ||
      DownloadQueueStatus.succeeded => const [],
    };
  }
}

/// Pill button that queues a failed or cancelled track again.
class _RetryButton extends StatelessWidget {
  const new({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        backgroundColor: AppColors.surfaceHigh,
        minimumSize: Size.zero,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.pill),
        textStyle: AppTextStyles.trackArtist.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      icon: Icon(context.icons.refresh, size: AppSpacing.lg),
      label: Text(l10n.retry),
    );
  }
}
