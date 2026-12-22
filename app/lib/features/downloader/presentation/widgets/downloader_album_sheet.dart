import 'package:alloy/core/utils/byte_format.dart';
import 'package:alloy/core/utils/duration_format.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:alloy/features/downloader/presentation/widgets/downloader_cover.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Share of the screen height the album sheet may cover.
const double _sheetHeightFactor = 0.85;

/// Shows the track list of [album] with per-track and whole-album downloads.
Future<void> showDownloaderAlbumSheet(
  BuildContext context, {
  required DownloadAlbum album,
  required bool enabled,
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
        enabled: enabled,
        onDownloadTrack: onDownloadTrack,
        onDownloadAlbum: onDownloadAlbum,
      ),
    ),
  );
}

/// Sheet with the tracks of a catalog album and its download actions.
class DownloaderAlbumSheet extends StatelessWidget {
  /// Creates the sheet for [album].
  const new({
    required this.album,
    required this.enabled,
    required this.onDownloadTrack,
    required this.onDownloadAlbum,
    super.key,
  });

  /// Album whose tracks are listed.
  final DownloadAlbum album;

  /// Whether downloads can start; false while another download runs.
  final bool enabled;

  /// Downloads one track of the album.
  final ValueChanged<DownloadTrack> onDownloadTrack;

  /// Downloads every track of the album.
  final ValueChanged<DownloadAlbum> onDownloadAlbum;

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
                onPressed: enabled
                    ? () {
                        Navigator.of(context).pop();
                        onDownloadAlbum(album);
                      }
                    : null,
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
                    enabled: enabled,
                    onDownload: () {
                      Navigator.of(context).pop();
                      onDownloadTrack(track);
                    },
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
class _AlbumTrackRow extends StatelessWidget {
  const new({
    required this.track,
    required this.enabled,
    required this.onDownload,
  });

  final DownloadTrack track;
  final bool enabled;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
          IconButton(
            onPressed: enabled ? onDownload : null,
            tooltip: l10n.downloaderDownloadTrack,
            icon: Icon(
              context.icons.downloader,
              color: enabled ? AppColors.accent : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
