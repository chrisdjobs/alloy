import 'package:alloy/core/utils/byte_format.dart';
import 'package:alloy/features/library/domain/duplicate_tracks.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
import 'package:material_ui/material_ui.dart';

/// Card that gathers the copies of one song.
///
/// The first copy is always kept: it cannot be selected and its control stays
/// disabled, while the following copies can be ticked for deletion.
class DuplicateGroupCard extends StatelessWidget {
  /// Creates the card for [group]; [onToggle] reports a selected copy.
  const new({
    required this.group,
    required this.locale,
    required this.selectedIds,
    required this.onToggle,
    super.key,
  });

  /// Copies of the song, the kept one first.
  final DuplicateGroup group;

  /// Locale of the formatted sizes.
  final String locale;

  /// Ids of the copies selected for deletion.
  final Set<String> selectedIds;

  /// Called with a copy when its selection control is tapped.
  final ValueChanged<Track> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final first = group.tracks.first;
    final artist = first.artist;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadii.card,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            artist == null
                                ? first.title
                                : '${first.title} · $artist',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.trackTitle,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            l10n.duplicatesCopies(group.tracks.length),
                            style: AppTextStyles.trackArtist.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      l10n.duplicatesKeep,
                      style: AppTextStyles.trackArtist.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (var index = 0; index < group.tracks.length; index++)
                _CopyRow(
                  track: group.tracks[index],
                  locale: locale,
                  kept: index == 0,
                  selected: selectedIds.contains(group.tracks[index].id),
                  onTap: index == 0
                      ? null
                      : () => onToggle(group.tracks[index]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One copy of the song: technical line, file path and selection control.
class _CopyRow extends StatelessWidget {
  const new({
    required this.track,
    required this.locale,
    required this.kept,
    required this.selected,
    this.onTap,
  });

  final Track track;
  final String locale;
  final bool kept;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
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
                    _technicalLine(track, locale),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.trackTitle,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    track.sourceItemId,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.trackArtist.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            _SelectionDot(
              selected: selected,
              enabled: !kept,
              color: Theme.of(context).colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Round control of a copy; disabled for the copy that is always kept.
class _SelectionDot extends StatelessWidget {
  const new({
    required this.selected,
    required this.enabled,
    required this.color,
  });

  final bool selected;
  final bool enabled;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final border = switch ((enabled, selected)) {
      (false, _) => AppColors.outline,
      (true, true) => color,
      (true, false) => AppColors.textMuted,
    };

    return Container(
      width: AppSizing.selectionDot,
      height: AppSizing.selectionDot,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: border, width: AppSizing.selectionDotStroke),
      ),
      child: selected
          ? Container(
              width: AppSizing.selectionDot / 2,
              height: AppSizing.selectionDot / 2,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            )
          : null,
    );
  }
}

/// "MP3 320 · 8 MB", built from what the tags reported.
String _technicalLine(Track track, String locale) {
  final parts = <String>[];
  final format = track.format;
  if (format != null && format.isNotEmpty) parts.add(format.toUpperCase());
  final bitrate = track.bitrateKbps;
  if (bitrate != null) parts.add('$bitrate');
  final size = track.fileSize;
  if (size != null) parts.add(formatBytes(size, locale: locale));
  return parts.isEmpty ? track.title : parts.join(' · ');
}
