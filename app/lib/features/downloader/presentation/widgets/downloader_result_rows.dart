import 'package:alloy/core/utils/byte_format.dart';
import 'package:alloy/core/utils/duration_format.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:alloy/features/downloader/presentation/widgets/downloader_cover.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Uppercase title above one group of catalog matches.
class DownloaderSectionTitle extends StatelessWidget {
  /// Creates the title.
  const new({required this.title, super.key});

  /// Text to draw, uppercased by the widget.
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xl,
        AppSpacing.page,
        AppSpacing.sm,
      ),
      child: Text(
        title.toUpperCase(),
        style: AppTextStyles.sectionHeader.copyWith(
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Row of an album match; opens the album sheet.
class DownloaderAlbumRow extends StatelessWidget {
  /// Creates the row for [album].
  const new({required this.album, required this.onTap, super.key});

  /// Album to draw.
  final DownloadAlbum album;

  /// Opens the track list of the album.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final subtitle = [
      if (album.artist?.trim().isNotEmpty ?? false) album.artist!,
      if (album.year case final year?) '$year',
      l10n.trackCount(album.trackCount),
    ].join(' · ');
    final meta = [
      if (album.bestFormat case final format?) format.label,
      if (album.totalSizeBytes case final size?)
        formatBytes(size, locale: locale),
    ].join(' · ');

    return InkWell(
      onTap: onTap,
      splashFactory: NoSplash.splashFactory,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: SizedBox(
          height: AppSizing.trackRow,
          child: Row(
            children: [
              DownloaderCover(url: album.coverUrl),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      album.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.trackTitle.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.trackArtist.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (meta.isNotEmpty)
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.label.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(context.icons.forward, size: 18, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Download control of a track row.
///
/// Shows a small spinner while the track is queued or downloading, so the
/// row stays still and the action cannot queue the same track twice.
class DownloaderTrackAction extends StatelessWidget {
  /// Creates the action.
  const new({required this.busy, required this.onDownload, super.key});

  /// Whether the track is already queued or downloading.
  final bool busy;

  /// Adds the track to the download queue.
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    if (busy) {
      return SizedBox(
        width: AppSizing.iconButton,
        height: AppSizing.iconButton,
        child: Center(
          child: SizedBox.square(
            dimension: AppSizing.inlineProgress,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      );
    }
    final l10n = AppLocalizations.of(context);
    return IconButton(
      onPressed: onDownload,
      tooltip: l10n.downloaderDownloadTrack,
      icon: Icon(context.icons.downloader, color: AppColors.accent),
    );
  }
}

/// Row of a track match with its download action.
class DownloaderTrackRow extends StatelessWidget {
  /// Creates the row for [track].
  const new({
    required this.track,
    required this.busy,
    required this.onDownload,
    super.key,
  });

  /// Track to draw.
  final DownloadTrack track;

  /// Whether the track is already queued or downloading.
  final bool busy;

  /// Adds the track to the download queue.
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final subtitle = [
      if (track.artist?.trim().isNotEmpty ?? false) track.artist!,
      if (track.album?.trim().isNotEmpty ?? false) track.album!,
    ].join(' · ');
    final meta = [
      track.format.label,
      if (track.sizeBytes case final size?) formatBytes(size, locale: locale),
    ].join(' · ');
    final duration = track.durationMs;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: SizedBox(
        height: AppSizing.trackRow,
        child: Row(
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
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (duration != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Text(
                formatTrackDuration(Duration(milliseconds: duration)),
                style: AppTextStyles.trackArtist.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            DownloaderTrackAction(busy: busy, onDownload: onDownload),
          ],
        ),
      ),
    );
  }
}
