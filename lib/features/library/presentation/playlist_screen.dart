import 'package:alloy/core/artwork/artwork_providers.dart';
import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_track_list.dart';
import 'package:alloy/features/library/presentation/playlists_notifier.dart';
import 'package:alloy/features/library/presentation/track_tile.dart';
import 'package:alloy/features/playlists/domain/playlist.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Detail of one playlist: cover, name, total length and its tracks.
class PlaylistScreen extends ConsumerWidget {
  /// Creates the detail for [playlist].
  const new({
    required this.playlist,
    required this.onBack,
    required this.onPlay,
    required this.onShuffleAll,
    this.currentTrackId,
    this.isPlaying = false,
    super.key,
  });

  /// Playlist shown by the screen.
  final Playlist playlist;

  /// Returns to the library tabs.
  final VoidCallback onBack;

  /// Opens a track from the list.
  final PlayTracksCallback onPlay;

  /// Starts the playlist in shuffle mode.
  final ShuffleTracksCallback onShuffleAll;

  /// Id of the track loaded in the player; its row marks itself.
  final String? currentTrackId;

  /// Whether the loaded track is playing.
  final bool isPlaying;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracks = ref.watch(playlistTracksProvider(playlist.id));
    final list = tracks.value;
    final cover = list == null || list.isEmpty
        ? playlist.artworkRef
        : list.first.artworkRef;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          AlloyPageHeader(
            title: AppLocalizations.of(context).playlist,
            leading: IconButton(
              onPressed: onBack,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: Icon(context.icons.back, color: AppColors.textPrimary),
            ),
          ),
          _Cover(playlist: playlist, artworkRef: cover),
          const SizedBox(height: AppSpacing.lg),
          _Header(playlist: playlist, tracks: list),
          const SizedBox(height: AppSpacing.lg),
          _Controls(tracks: list, onPlay: onPlay, onShuffleAll: onShuffleAll),
          const SizedBox(height: AppSpacing.sm),
          Expanded(child: _tracks(context, tracks, list)),
        ],
      ),
    );
  }

  Widget _tracks(
    BuildContext context,
    AsyncValue<List<Track>> tracks,
    List<Track>? list,
  ) {
    final l10n = AppLocalizations.of(context);

    return switch (tracks) {
      AsyncValue(hasError: true) => Center(
        child: Text(
          l10n.error,
          style: AppTextStyles.body.copyWith(color: AppColors.error),
        ),
      ),
      AsyncValue(:final value?) when value.isEmpty => Center(
        child: Text(
          l10n.playlistEmpty,
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
      ),
      AsyncValue(:final value?) => ListView.builder(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        itemCount: value.length,
        itemBuilder: (context, index) {
          final track = value[index];
          return TrackTile(
            track: track,
            isCurrent: track.id == currentTrackId,
            isPlaying: isPlaying,
            onTap: () => onPlay(value, index),
          );
        },
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _Cover extends StatelessWidget {
  const new({required this.playlist, this.artworkRef});

  final Playlist playlist;
  final ArtworkRef? artworkRef;

  @override
  Widget build(BuildContext context) {
    final favorites = playlist.kind == PlaylistKind.favorites;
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
              ? Icon(
                  favorites
                      ? context.icons.favoriteFilled
                      : context.icons.track,
                  size: 40,
                  color: AppColors.textMuted,
                )
              : _CoverArtwork(artworkRef: artwork),
        ),
      ),
    );
  }
}

/// Sharp version of the first track cover, filling the playlist header.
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

class _Header extends StatelessWidget {
  const new({required this.playlist, required this.tracks});

  final Playlist playlist;
  final List<Track>? tracks;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = playlist.kind == PlaylistKind.favorites
        ? l10n.favorites
        : playlist.name;
    final total = tracks?.fold(
      Duration.zero,
      (sum, track) => sum + (track.duration ?? Duration.zero),
    );
    final subtitle = total == null
        ? l10n.trackCount(playlist.trackCount)
        : '${l10n.trackCount(tracks!.length)} · '
              '${l10n.durationMinutes(total.inMinutes)}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Column(
        children: [
          Text(
            name,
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

class _Controls extends StatelessWidget {
  const new({
    required this.tracks,
    required this.onPlay,
    required this.onShuffleAll,
  });

  final List<Track>? tracks;
  final PlayTracksCallback onPlay;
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
