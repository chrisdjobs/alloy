import 'dart:async';

import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/artwork/artwork_visual.dart';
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
import 'package:alloy/features/library/domain/music_source.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/artwork_visual_transition.dart';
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
    required this.skipInitialScan,
    required this.excludedFolders,
    required this.homeSections,
    required this.hiddenHomeSections,
    required this.homeGradientFromCover,
    required this.artworkRef,
    required this.onPlay,
    required this.onShuffleAll,
    required this.onOpenFavorites,
    required this.onOpenTopPlayed,
    required this.onOpenLyrics,
    required this.onChooseFolder,
    required this.onRetry,
    super.key,
  });

  /// Library tracks and their load state.
  final AsyncValue<List<Track>> tracks;

  /// Source of the play history behind the mixes and statistics.
  final LibraryRepository repository;

  /// Whether the device rescan at app start must be skipped.
  ///
  /// It is set on a first install, where the onboarding already ran the scan.
  final bool skipInitialScan;

  /// Folders the device rescan skips, on top of the built-in ones.
  final List<String> excludedFolders;

  /// Home sections shown, in display order.
  final List<HomeSection> homeSections;

  /// Home sections the listener switched off.
  final List<HomeSection> hiddenHomeSections;

  /// Whether the Home header glow follows the playing track's cover instead
  /// of the active app icon preset.
  final bool homeGradientFromCover;

  /// Cover of the playing track; null while nothing plays or it has none.
  final ArtworkRef? artworkRef;

  /// Opens a track from a carousel.
  final PlayTracksCallback onPlay;

  /// Starts the whole library in shuffle mode.
  final ShuffleTracksCallback onShuffleAll;

  /// Opens the favorites destination.
  final VoidCallback onOpenFavorites;

  /// Opens the full top played ranking.
  final VoidCallback onOpenTopPlayed;

  /// Opens the full Lyrics screen.
  final VoidCallback onOpenLyrics;

  /// Opens the folder picker for the empty state.
  final VoidCallback onChooseFolder;

  /// Reloads the library after a failure.
  final VoidCallback onRetry;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with ArtworkVisualTransition<HomeScreen> {
  HomePeriod _period = HomePeriod.week;

  /// Window and data last loaded. The selected period changes immediately,
  /// but its queries resolve asynchronously; keeping the previous window on
  /// screen stops the ranking and the chart from collapsing while they load.
  HomePeriod _shownPeriod = HomePeriod.week;
  HomePlayHistory _history = HomePlayHistory.empty;

  @override
  void initState() {
    super.initState();
    // Rescan the device once per app start, so new files show up without a
    // manual scan; the banner below reports its progress.
    if (!widget.skipInitialScan && widget.repository.supportsDeviceScan) {
      unawaited(
        widget.repository.scanDevice(excludedFolders: widget.excludedFolders),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final value = widget.tracks.value;
    final tracks = value != null && value.isNotEmpty ? value : null;
    final fresh = ref
        .watch(homePlayHistoryProvider(widget.repository, _period))
        .value;
    if (fresh != null) {
      _history = fresh;
      _shownPeriod = _period;
    }
    final history = _history;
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
    final activity = activityPoints(_shownPeriod, history.daily);
    final summary = activitySummary(
      activity,
      tracks == null ? Duration.zero : averageTrackLength(tracks),
    );
    final statistics = tracks == null ? null : homeStatistics(tracks);
    final lyrics = tracks == null ? null : lyricsBreakdown(tracks);
    final visibleSections = [
      for (final section in widget.homeSections)
        if (!widget.hiddenHomeSections.contains(section)) section,
    ];
    final coverRef = widget.homeGradientFromCover ? widget.artworkRef : null;
    final coverVisual = coverRef == null
        ? null
        : watchArtworkVisual((artworkRef: coverRef, size: ArtworkSize.small));
    final showsQuickAccess = visibleSections.contains(HomeSection.quickAccess);
    final sectionWidgets = <HomeSection, List<Widget>>{
      HomeSection.mixesForYou: [
        if (mixes.isNotEmpty) ...[
          SectionHeader(title: l10n.mixesForYou),
          MixCarousel(
            mixes: mixes,
            onPlay: (mix) => widget.onPlay(mix.tracks, 0),
          ),
        ],
      ],
      HomeSection.recentlyPlayed: [
        SectionHeader(title: l10n.recentlyAdded),
        TrackCarousel(tracks: recent, onPlay: widget.onPlay),
        if (albums.isNotEmpty) ...[
          SectionHeader(title: l10n.libraryAlbums),
          AlbumCarousel(
            albums: albums,
            onPlay: (album) => widget.onPlay(album.tracks, 0),
          ),
        ],
      ],
      HomeSection.mostPlayed: [
        MostPlayedList(
          entries: played,
          period: _period,
          shownPeriod: _shownPeriod,
          onPeriodChanged: (period) => setState(() => _period = period),
          onPlay: widget.onPlay,
        ),
      ],
      HomeSection.activity: [
        SectionHeader(title: l10n.activity),
        ActivityChart(points: activity, summary: summary, period: _shownPeriod),
      ],
      HomeSection.statistics: [
        if (statistics != null && lyrics != null) ...[
          SectionHeader(title: l10n.statistics),
          StatisticsCard(
            statistics: statistics,
            lyrics: lyrics,
            onOpenLyrics: widget.onOpenLyrics,
          ),
        ],
      ],
    };

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        HomeHeader(
          title: l10n.homeTitle,
          gradientFromCover: widget.homeGradientFromCover,
          coverColorArgb: coverVisual?.accentColorArgb,
          quickActions: tracks == null || !showsQuickAccess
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
                    label: l10n.topPlayed,
                    icon: context.icons.topPlayed,
                    onTap: widget.onOpenTopPlayed,
                  ),
                ],
        ),
        StreamBuilder<ScanProgress>(
          stream: widget.repository.scanProgress,
          builder: (context, snapshot) {
            final progress = snapshot.data;
            if (progress == null || progress.isComplete) {
              return const SizedBox.shrink();
            }
            return _DeviceScanBanner(progress: progress);
          },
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
            for (final section in visibleSections) ...?sectionWidgets[section],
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

/// Progress of the device rescan that runs when the app starts.
///
/// It sits under the header while the scan runs and disappears once the last
/// event reports completion.
class _DeviceScanBanner extends StatelessWidget {
  const new({required this.progress});

  final ScanProgress progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        0,
      ),
      child: Row(
        children: [
          SizedBox.square(
            dimension: AppSizing.inlineProgress,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              l10n.scanDeviceProgress(progress.filesRead, progress.filesFound),
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
