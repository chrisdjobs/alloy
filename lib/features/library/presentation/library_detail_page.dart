import 'package:alloy/core/artwork/artwork_providers.dart';
import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_track_list.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Page shared by the library details: header, cover, title block, controls
/// and list.
class LibraryDetailPage extends StatelessWidget {
  /// Creates the page.
  const new({
    required this.title,
    required this.onBack,
    required this.cover,
    required this.header,
    required this.list,
    this.controls,
    super.key,
  });

  /// Title shown next to the back arrow.
  final String title;

  /// Returns to the library tabs.
  final VoidCallback onBack;

  /// Large cover under the header.
  final Widget cover;

  /// Name and subtitle of the detail.
  final Widget header;

  /// Play and shuffle buttons; omitted while there is nothing to play.
  final Widget? controls;

  /// Tracks or albums of the detail.
  final Widget list;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          AlloyPageHeader(
            title: title,
            leading: IconButton(
              onPressed: onBack,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: Icon(context.icons.back, color: AppColors.textPrimary),
            ),
          ),
          cover,
          const SizedBox(height: AppSpacing.lg),
          header,
          const SizedBox(height: AppSpacing.lg),
          if (controls case final controls?) ...[
            controls,
            const SizedBox(height: AppSpacing.sm),
          ],
          Expanded(child: list),
        ],
      ),
    );
  }
}

/// Wide cover block shared by the library details.
class LibraryDetailCover extends StatelessWidget {
  /// Creates the cover.
  const new({required this.artworkRef, required this.placeholder, super.key});

  /// Cover to draw; null shows [placeholder] over the surface color.
  final ArtworkRef? artworkRef;

  /// Glyph shown while there is no cover.
  final IconData placeholder;

  @override
  Widget build(BuildContext context) {
    final artwork = artworkRef;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: AspectRatio(
        aspectRatio: 1.55,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadii.cardLarge,
          ),
          child: artwork == null
              ? Icon(placeholder, size: 40, color: AppColors.textMuted)
              : _CoverArtwork(artworkRef: artwork),
        ),
      ),
    );
  }
}

/// Sharp version of the detail cover, filling the block.
class _CoverArtwork extends ConsumerWidget {
  const new({required this.artworkRef});

  final ArtworkRef artworkRef;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visual = ref
        .watch(
          artworkVisualProvider((
            artworkRef: artworkRef,
            size: ArtworkSize.large,
          )),
        )
        .value;

    if (visual == null) return const SizedBox.expand();
    return Image.memory(visual.cover, fit: BoxFit.cover, gaplessPlayback: true);
  }
}

/// Name and subtitle of a library detail, centered under the cover.
class LibraryDetailHeader extends StatelessWidget {
  /// Creates the block.
  const new({required this.title, required this.subtitle, super.key});

  /// Name of the playlist, album or artist.
  final String title;

  /// Secondary line under the name.
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Column(
        children: [
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTextStyles.headline.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Play and shuffle buttons of a library detail.
class LibraryDetailControls extends StatelessWidget {
  /// Creates the controls for [tracks].
  const new({
    required this.tracks,
    required this.onPlay,
    required this.onShuffleAll,
    super.key,
  });

  /// Tracks the buttons act on; null or empty disables them.
  final List<Track>? tracks;

  /// Opens the list from its first track.
  final PlayTracksCallback onPlay;

  /// Starts the list in shuffle mode.
  final ShuffleTracksCallback onShuffleAll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final list = tracks;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FilledButton.icon(
          onPressed: list == null || list.isEmpty
              ? null
              : () => onPlay(list, 0),
          icon: Icon(context.icons.play, size: 18),
          label: Text(l10n.play),
        ),
        const SizedBox(width: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: list == null || list.isEmpty
              ? null
              : () => onShuffleAll(list),
          icon: Icon(context.icons.shuffle, size: 18),
          label: Text(l10n.shuffle),
        ),
      ],
    );
  }
}
