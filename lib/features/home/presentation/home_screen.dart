import 'package:alloy/features/home/domain/home_sections.dart';
import 'package:alloy/features/home/presentation/home_callbacks.dart';
import 'package:alloy/features/home/presentation/home_play_history.dart';
import 'package:alloy/features/home/presentation/widgets/activity_chart.dart';
import 'package:alloy/features/home/presentation/widgets/home_header.dart';
import 'package:alloy/features/home/presentation/widgets/media_carousel.dart';
import 'package:alloy/features/home/presentation/widgets/mix_carousel.dart';
import 'package:alloy/features/home/presentation/widgets/most_played_list.dart';
import 'package:alloy/features/home/presentation/widgets/statistics_card.dart';
import 'package:alloy/features/library/domain/library_repository.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/no_tracks_state.dart';
import 'package:alloy/shared/widgets/retry_message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Home: accent glow, quick actions, mixes, recent music and statistics.
///
/// The library stream, the play history and the playback callbacks come from
/// the router, so this feature only imports the library's domain.
class HomeScreen extends ConsumerStatefulWidget {
  /// Creates the home screen.
  const new({
    required this.tracks,
    required this.repository,
    required this.onPlay,
    required this.onShuffleAll,
    required this.onOpenFavorites,
    required this.onOpenLyrics,
    required this.onChooseFolder,
    required this.onRetry,
    super.key,
  });

  /// Library tracks and their load state.
  final AsyncValue<List<Track>> tracks;

  /// Source of the play history behind the mixes and statistics.
  final LibraryRepository repository;

  /// Opens a track from a carousel.
  final PlayTracksCallback onPlay;

  /// Starts the whole library in shuffle mode.
  final ShuffleTracksCallback onShuffleAll;

  /// Opens the favorites destination.
  final VoidCallback onOpenFavorites;

  /// Opens the full Lyrics screen.
  final VoidCallback onOpenLyrics;

  /// Opens the folder picker for the empty state.
  final VoidCallback onChooseFolder;

  /// Reloads the library after a failure.
  final VoidCallback onRetry;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final GlobalKey _recentKey = GlobalKey();
  HomePeriod _period = HomePeriod.week;

  Future<void> _scrollTo(GlobalKey key) async {
    final target = key.currentContext;
    if (target == null) return;
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final value = widget.tracks.value;
    final tracks = value != null && value.isNotEmpty ? value : null;
    final history =
        ref.watch(homePlayHistoryProvider(widget.repository, _period)).value ??
        HomePlayHistory.empty;
    final recent = tracks == null
        ? const <Track>[]
        : recentlyAddedTracks(tracks);
    final albums = tracks == null ? const <HomeAlbum>[] : libraryAlbums(tracks);
    final mixes = tracks == null
        ? const <HomeMix>[]
        : mixesForYou(tracks, history.counts);
    final played = tracks == null
        ? const <MostPlayedEntry>[]
        : mostPlayed(tracks, history.counts, limit: tracks.length);
    final activity = activityPoints(_period, history.daily);
    final summary = activitySummary(
      activity,
      tracks == null ? Duration.zero : averageTrackLength(tracks),
    );
    final statistics = tracks == null ? null : homeStatistics(tracks);
    final lyrics = tracks == null ? null : lyricsBreakdown(tracks);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        HomeHeader(
          title: l10n.homeTitle,
          quickActions: tracks == null
              ? const []
              : [
                  QuickAccessCard(
                    label: l10n.shuffle,
                    icon: context.icons.shuffle,
                    onTap: () => widget.onShuffleAll(tracks),
                  ),
                  QuickAccessCard(
                    label: l10n.favorites,
                    icon: context.icons.favorite,
                    onTap: widget.onOpenFavorites,
                  ),
                  QuickAccessCard(
                    label: l10n.recentlyAdded,
                    icon: context.icons.recent,
                    onTap: () => _scrollTo(_recentKey),
                  ),
                ],
        ),
        ...switch (widget.tracks) {
          AsyncValue(hasError: true) => [
            RetryMessage(
              message: l10n.error,
              actionLabel: l10n.retry,
              onAction: widget.onRetry,
            ),
          ],
          AsyncValue(:final value?) when value.isEmpty => [
            NoTracksState(onChooseFolder: widget.onChooseFolder),
          ],
          AsyncValue(hasValue: true) => [
            if (mixes.isNotEmpty) ...[
              SectionHeader(title: l10n.mixesForYou),
              MixCarousel(
                mixes: mixes,
                onPlay: (mix) => widget.onPlay(mix.tracks, 0),
              ),
            ],
            SectionHeader(key: _recentKey, title: l10n.recentlyAdded),
            TrackCarousel(tracks: recent, onPlay: widget.onPlay),
            if (albums.isNotEmpty) ...[
              SectionHeader(title: l10n.libraryAlbums),
              AlbumCarousel(
                albums: albums,
                onPlay: (album) => widget.onPlay(album.tracks, 0),
              ),
            ],
            MostPlayedList(
              entries: played,
              period: _period,
              onPeriodChanged: (period) => setState(() => _period = period),
              onPlay: widget.onPlay,
            ),
            SectionHeader(title: l10n.activity),
            ActivityChart(points: activity, summary: summary, period: _period),
            SectionHeader(title: l10n.statistics),
            if (statistics != null && lyrics != null)
              StatisticsCard(
                statistics: statistics,
                lyrics: lyrics,
                onOpenLyrics: widget.onOpenLyrics,
              ),
            const SizedBox(height: AppSpacing.xl),
          ],
          _ => const [
            Padding(
              padding: EdgeInsets.all(AppSpacing.xxl),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
        },
      ],
    );
  }
}
