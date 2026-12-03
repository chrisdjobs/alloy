import 'package:alloy/core/utils/byte_format.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
import 'package:material_ui/material_ui.dart';

/// Tracks behind a storage row, such as the duplicate copies or the ones that
/// were never played.
class TrackListScreen extends StatelessWidget {
  /// Creates the list with [tracks]; [onPlay] queues the list from a row.
  const new({
    required this.title,
    required this.emptyLabel,
    required this.tracks,
    required this.onPlay,
    super.key,
  });

  /// Title shown next to the back arrow.
  final String title;

  /// Message shown when [tracks] is empty.
  final String emptyLabel;

  /// Tracks to list.
  final List<Track> tracks;

  /// Queues [tracks] from the tapped row.
  final void Function(List<Track> tracks, int index) onPlay;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();

    return SettingsSubScreen(
      title: title,
      children: [
        if (tracks.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              0,
            ),
            child: Text(
              emptyLabel,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          for (var index = 0; index < tracks.length; index++)
            _TrackRow(
              track: tracks[index],
              locale: locale,
              onTap: () => onPlay(tracks, index),
            ),
      ],
    );
  }
}

class _TrackRow extends StatelessWidget {
  const new({required this.track, required this.locale, required this.onTap});

  final Track track;
  final String locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = track.fileSize;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: SizedBox(
          height: AppSizing.trackRow,
          child: Row(
            children: [
              ArtworkImage(artworkRef: track.artworkRef),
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
                      style: AppTextStyles.trackTitle,
                    ),
                    if (track.artist != null)
                      Text(
                        track.artist!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.trackArtist.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (size != null)
                Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.sm),
                  child: Text(
                    formatBytes(size, locale: locale),
                    style: AppTextStyles.trackArtist.copyWith(
                      color: AppColors.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
