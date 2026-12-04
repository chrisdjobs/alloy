import 'package:alloy/features/library/domain/lyrics_categories.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/library_track_list.dart';
import 'package:alloy/features/library/presentation/track_tile.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Full-screen list of the library tracks grouped by their lyrics.
///
/// Playback is injected by the router, like the search screen, so this feature
/// never imports the player's presentation layer.
class LyricsScreen extends ConsumerStatefulWidget {
  /// Creates the screen.
  const new({
    required this.onPlay,
    required this.onPlayNext,
    required this.onAddToQueue,
    this.currentTrackId,
    this.isPlaying = false,
    super.key,
  });

  /// Opens a track from the filtered list.
  final PlayTracksCallback onPlay;

  /// Inserts a track right after the current one.
  final ValueChanged<Track> onPlayNext;

  /// Appends a track to the end of the queue.
  final ValueChanged<Track> onAddToQueue;

  /// Id of the track loaded in the player; its row marks itself.
  final String? currentTrackId;

  /// Whether the loaded track is playing.
  final bool isPlaying;

  @override
  ConsumerState<LyricsScreen> createState() => _LyricsScreenState();
}

class _LyricsScreenState extends ConsumerState<LyricsScreen> {
  LyricsFilter? _filter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AlloyPageHeader(
            title: l10n.lyrics,
            leading: IconButton(
              onPressed: () => context.pop(),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: Icon(context.icons.back, color: AppColors.textPrimary),
            ),
          ),
          Expanded(
            child: switch (ref.watch(libraryProvider)) {
              AsyncValue(:final value?) => _LyricsBody(
                library: lyricsLibrary(value),
                filter: _filter,
                onFilterChanged: (filter) => setState(() => _filter = filter),
                onPlay: widget.onPlay,
                onPlayNext: widget.onPlayNext,
                onAddToQueue: widget.onAddToQueue,
                currentTrackId: widget.currentTrackId,
                isPlaying: widget.isPlaying,
              ),
              AsyncValue(hasError: true) => Center(
                child: Text(
                  l10n.error,
                  style: AppTextStyles.body.copyWith(color: AppColors.error),
                ),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

/// Filter chips plus the tracks of the active filter.
class _LyricsBody extends StatelessWidget {
  const new({
    required this.library,
    required this.filter,
    required this.onFilterChanged,
    required this.onPlay,
    required this.onPlayNext,
    required this.onAddToQueue,
    required this.currentTrackId,
    required this.isPlaying,
  });

  final LyricsLibrary library;
  final LyricsFilter? filter;
  final ValueChanged<LyricsFilter> onFilterChanged;
  final PlayTracksCallback onPlay;
  final ValueChanged<Track> onPlayNext;
  final ValueChanged<Track> onAddToQueue;
  final String? currentTrackId;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final active = filter ?? _firstNonEmpty(library);
    final visible = library.tracksFor(active);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Row(
            children: [
              for (final option in LyricsFilter.values)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: AppChoiceChip(
                    label: '${_label(l10n, option)} ${library.count(option)}',
                    selected: active == option,
                    onTap: () => onFilterChanged(option),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: Text(
                    l10n.noTracksFound,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final track = visible[index];
                    return TrackTile(
                      track: track,
                      showDuration: true,
                      isCurrent: track.id == currentTrackId,
                      isPlaying: isPlaying,
                      onTap: () => onPlay(visible, index),
                      onPlayNext: onPlayNext,
                      onAddToQueue: onAddToQueue,
                    );
                  },
                ),
        ),
      ],
    );
  }

  String _label(AppLocalizations l10n, LyricsFilter filter) => switch (filter) {
    LyricsFilter.synced => l10n.lyricsSynced,
    LyricsFilter.textOnly => l10n.lyricsTextOnly,
    LyricsFilter.none => l10n.lyricsNone,
  };

  /// First category with tracks, so the screen never opens on an empty list.
  LyricsFilter _firstNonEmpty(LyricsLibrary library) {
    for (final option in LyricsFilter.values) {
      if (library.count(option) > 0) return option;
    }
    return LyricsFilter.synced;
  }
}
