import 'package:alloy/features/downloader/presentation/downloader_notifier.dart';
import 'package:alloy/features/downloader/presentation/downloader_queue_item.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Compact entry to the download queue, shown while the queue has items.
///
/// Tapping it opens the queue sheet with live progress, the status of every
/// track and its retry and cancel actions.
class DownloaderQueueSummary extends ConsumerWidget {
  /// Creates the summary row.
  const new({required this.onTap, super.key});

  /// Opens the queue sheet.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(downloaderProvider.select((state) => state.queue));
    if (queue.isEmpty) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final active = queue.any(_isActive);
    final summary = _summary(l10n, queue, active: active);
    final failedText = summary.failed > 0
        ? l10n.downloaderQueueFailedCount(summary.failed)
        : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.md,
      ),
      child: Material(
        color: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadii.card,
          side: BorderSide(color: AppColors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                if (active)
                  SizedBox.square(
                    dimension: AppSizing.inlineProgress,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  )
                else
                  Icon(
                    context.icons.downloader,
                    size: AppSizing.inlineProgress,
                    color: AppColors.textSecondary,
                  ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: summary.text),
                        if (failedText != null)
                          TextSpan(
                            text: ' · $failedText',
                            style: const TextStyle(color: AppColors.error),
                          ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.trackArtist.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  context.icons.forward,
                  size: AppSizing.inlineProgress,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

bool _isActive(DownloadQueueItem item) {
  return item.status == DownloadQueueStatus.queued ||
      item.status == DownloadQueueStatus.downloading;
}

({String text, int failed}) _summary(
  AppLocalizations l10n,
  List<DownloadQueueItem> queue, {
  required bool active,
}) {
  final failed = queue
      .where((item) => item.status == DownloadQueueStatus.failed)
      .length;
  if (!active) {
    final succeeded = queue
        .where((item) => item.status == DownloadQueueStatus.succeeded)
        .length;
    return (
      text: l10n.downloaderBatchResult(succeeded, queue.length),
      failed: failed,
    );
  }
  final finished = queue.where((item) => !_isActive(item)).length;
  final current = (finished + 1).clamp(1, queue.length);
  return (
    text: l10n.downloaderQueueSummaryActive(current, queue.length),
    failed: failed,
  );
}
