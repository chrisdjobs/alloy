import 'package:alloy/core/utils/byte_format.dart';
import 'package:alloy/core/utils/duration_format.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:alloy/features/downloader/presentation/downloader_notifier.dart';
import 'package:alloy/features/downloader/presentation/downloader_queue_item.dart';
import 'package:alloy/features/downloader/presentation/widgets/downloader_cover.dart';
import 'package:alloy/features/downloader/presentation/widgets/downloader_result_rows.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Share of the screen height the album sheet may cover.
const double _sheetHeightFactor = 0.85;

/// Shows the track list of [album] with per-track and whole-album downloads.
Future<void> showDownloaderAlbumSheet(
  BuildContext context, {
  required DownloadAlbum album,
  required ValueChanged<DownloadTrack> onDownloadTrack,
  required ValueChanged<DownloadAlbum> onDownloadAlbum,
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
      child: DownloaderAlbumSheet(
        album: album,
        onDownloadTrack: onDownloadTrack,
        onDownloadAlbum: onDownloadAlbum,
      ),
    ),
  );
}

/// Sheet with the tracks of a catalog album and its download actions.
///
/// Tracks stay usable while the queue runs: tapping one adds it to the queue
/// without closing the sheet, and tracks already queued or downloading show a
/// spinner instead of the download button.
class DownloaderAlbumSheet extends ConsumerWidget {
  /// Creates the sheet for [album].
  const new({
    required this.album,
    required this.onDownloadTrack,
    required this.onDownloadAlbum,
    super.key,
  });

  /// Album whose tracks are listed.
  final DownloadAlbum album;

  /// Adds one track of the album to the download queue.
  final ValueChanged<DownloadTrack> onDownloadTrack;

  /// Adds every track of the album to the download queue.
  final ValueChanged<DownloadAlbum> onDownloadAlbum;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allBusy = ref.watch(
      downloaderProvider.select(
        (state) =>
            album.tracks.isNotEmpty &&
            album.tracks.every(
              (track) => state.queue.any(
                (item) => item.isActive && item.track.id == track.id,
              ),
            ),
      ),
    );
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
              child: Row(
                children: [
                  DownloaderCover(
                    url: album.coverUrl,
                    size: AppSizing.trackEditCover,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          album.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.title,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (meta.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.label.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: FilledButton.icon(
                onPressed: allBusy
                    ? null
                    : () {
                        Navigator.of(context).pop();
                        onDownloadAlbum(album);
                      },
                icon: Icon(context.icons.downloader),
                label: Text(l10n.downloaderDownloadAlbum),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                itemCount: album.tracks.length,
                itemBuilder: (context, index) {
                  final track = album.tracks[index];
                  return _AlbumTrackRow(
                    track: track,
                    onDownload: () => onDownloadTrack(track),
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

/// Row of one track inside the album sheet.
class _AlbumTrackRow extends ConsumerWidget {
  const new({required this.track, required this.onDownload});

  final DownloadTrack track;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(
      downloaderProvider.select(
        (state) => state.queue.any(
          (item) => item.isActive && item.track.id == track.id,
        ),
      ),
    );
    final locale = Localizations.localeOf(context).toLanguageTag();
    final duration = track.durationMs;
    final number = track.trackNumber;
    final meta = [
      track.format.label,
      if (track.sizeBytes case final size?) formatBytes(size, locale: locale),
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Row(
        children: [
          SizedBox(
            width: AppSpacing.xl,
            child: Text(
              number == null ? '' : '$number',
              textAlign: TextAlign.center,
              style: AppTextStyles.trackArtist.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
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
    );
  }
}
