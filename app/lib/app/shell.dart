import 'dart:async';

import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/opened_track.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/add_to_playlist_sheet.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/library_view_options.dart';
import 'package:alloy/features/library/presentation/playlists_notifier.dart';
import 'package:alloy/features/library/presentation/track_details_sheet.dart';
import 'package:alloy/features/player/presentation/mini_player.dart';
import 'package:alloy/features/player/presentation/now_playing_screen.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:alloy/features/player/presentation/player_panel_provider.dart';
import 'package:alloy/features/player/presentation/widgets/overflow_menu.dart';
import 'package:alloy/features/player/presentation/widgets/playback_rate_sheet.dart';
import 'package:alloy/features/player/presentation/widgets/sleep_timer_sheet.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/updater/presentation/update_prompt.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/gradient_presets_provider.dart';
import 'package:alloy/shared/design/gradients.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:alloy/shared/widgets/artwork_visual_transition.dart';
import 'package:alloy/shared/widgets/preset_glow.dart';
import 'package:alloy/shared/widgets/tbd_placeholder.dart';
import 'package:flutter/physics.dart' show SpringDescription, SpringSimulation;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Width at which the shell switches from bottom navigation to a sidebar.
const double shellBreakpoint = 600;

/// Vertical speed (px/s) that closes the panel in the fling direction.
const double _panelFlingVelocity = 500;

/// Fraction of the travel a downward drag must cover before a release without
/// a fling closes the panel.
///
/// Below it the panel returns to full screen, so a short drag never leaves it
/// half open over the mini-player.
const double _panelCommitThreshold = 0.15;

/// Spring used to settle the panel after a drag.
const SpringDescription _panelSpring = SpringDescription(
  mass: 1,
  stiffness: 260,
  damping: 32,
);

/// Persistent shell around the top-level destinations.
class AdaptiveShell extends ConsumerStatefulWidget {
  /// Creates the shell around [navigationShell].
  const new({required this.navigationShell, super.key});

  /// Branch navigator managed by go_router.
  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AdaptiveShell> createState() => _AdaptiveShellState();
}

class _AdaptiveShellState extends ConsumerState<AdaptiveShell>
    with
        SingleTickerProviderStateMixin,
        ArtworkVisualTransition<AdaptiveShell> {
  late final AnimationController _panelController;
  late final PlayerPanelController _panelActions;

  var _panelTravel = 0.0;
  var _dragStartY = 0.0;
  var _dragStartT = 0.0;
  var _isDragging = false;

  /// Last non-zero vertical movement of the current drag, in logical pixels.
  ///
  /// Positive means the finger was moving down. A release on the way down
  /// commits to closing once the drag passes the threshold; a release on the
  /// way up returns the sheet to full screen.
  var _dragDelta = 0.0;

  /// Sleep timer that pauses playback when it fires.
  Timer? _sleepTimer;

  /// Track that must end before playback pauses; null while no such timer runs.
  String? _sleepEndTrackId;

  @override
  void initState() {
    super.initState();
    _panelController = AnimationController(
      vsync: this,
      duration: AppDurations.playerOpen,
      value: 0,
    );
    _panelActions = ref.read(playerPanelProvider)
      ..controller = _panelController;
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _panelActions.controller = null;
    _panelController.dispose();
    super.dispose();
  }

  void _select(AppTab tab) {
    // The wide layout keeps the rail reachable while the panel is open, so
    // Discover could be entered with the now-playing panel covering it.
    if (tab == AppTab.discover) _panelActions.collapse();
    // Branch index and tab index share the `AppTab` order (see the router).
    final index = AppTab.values.indexOf(tab);
    final current = index == widget.navigationShell.currentIndex;
    // Re-tapping the library leaves any open detail and shows its section
    // tabs; the detail lives in a provider, not in the branch route.
    if (current && tab == AppTab.library) {
      ref.read(libraryOpenDetailProvider.notifier).clear();
    }
    widget.navigationShell.goBranch(index, initialLocation: current);
  }

  void _onPanelDragStart(DragStartDetails details) {
    _dragStartY = details.globalPosition.dy;
    _dragStartT = _panelController.value;
    _dragDelta = 0;
    _isDragging = true;
    _panelController.stop();
  }

  void _onPanelDragUpdate(DragUpdateDetails details) {
    if (!_isDragging || _panelTravel <= 0) return;
    if (details.delta.dy != 0) _dragDelta = details.delta.dy;
    final dy = details.globalPosition.dy - _dragStartY;
    // Dragging up expands the sheet; dragging down moves it off screen.
    _panelController.value = (_dragStartT - dy / _panelTravel).clamp(0.0, 1.0);
  }

  void _onPanelDragEnd(DragEndDetails details) {
    if (!_isDragging) return;
    _isDragging = false;
    _settlePanel(details.primaryVelocity ?? 0);
  }

  void _onPanelDragCancel() {
    if (!_isDragging) return;
    _isDragging = false;
    _settlePanel(0);
  }

  /// Settles the panel to 0 or 1 with a spring, honouring the fling velocity.
  ///
  /// A downward fling or a downward drag past [_panelCommitThreshold] closes
  /// the panel; anything else returns it to full screen. The panel never stays
  /// half open over the mini-player. The spring snaps to the exact target,
  /// since its tolerance alone would stop a hair short and keep the collapsed
  /// panel on screen.
  void _settlePanel(double velocity) {
    final current = _panelController.value;
    final movedDown = _dragStartT - current;
    final closes =
        velocity > _panelFlingVelocity ||
        (movedDown >= _panelCommitThreshold && _dragDelta > 0);
    final target = closes ? 0.0 : 1.0;
    _panelController.animateWith(
      SpringSimulation(
        _panelSpring,
        current,
        target,
        _panelTravel <= 0 ? 0 : -velocity / _panelTravel,
        snapToEnd: true,
      ),
    );
  }

  /// Runs the overflow action chosen in the now-playing panel.
  void _onMenuAction(NowPlayingMenuAction action) {
    final track = ref.read(playerProvider).value?.track;
    if (track == null) return;
    switch (action) {
      case NowPlayingMenuAction.toggleFavorite:
        unawaited(
          ref.read(playlistsProvider.notifier).toggleFavorite(track.id),
        );
      case NowPlayingMenuAction.addToPlaylist:
        unawaited(showAddToPlaylistSheet(context, track));
      case NowPlayingMenuAction.addToQueue:
        unawaited(ref.read(playerProvider.notifier).addToQueue(track));
      case NowPlayingMenuAction.sleepTimer:
        unawaited(_pickSleepTimer(track));
      case NowPlayingMenuAction.playbackRate:
        unawaited(_showPlaybackRate());
      case NowPlayingMenuAction.viewAlbum:
        _openAlbum(track);
      case NowPlayingMenuAction.viewArtist:
        _openArtist(track);
      case NowPlayingMenuAction.editTrack:
        _panelActions.collapse();
        unawaited(context.push('/track-edit', extra: track));
      case NowPlayingMenuAction.details:
        unawaited(showTrackDetailsSheet(context, track));
      case NowPlayingMenuAction.equalizer:
        _panelActions.collapse();
        // `go` (not `push`) so the router builds the settings branch stack:
        // Me > Audio > Equalizer. Pushing from another branch would open the
        // equalizer over the current tab and Back would skip Audio and Me.
        context.go('/settings/audio/equalizer');
      case NowPlayingMenuAction.stop:
        unawaited(ref.read(playerProvider.notifier).stop());
      case NowPlayingMenuAction.deleteFromPhone:
        unawaited(_deleteFromPhone(track));
    }
  }

  /// Asks when playback should stop and arms the chosen timer.
  Future<void> _pickSleepTimer(Track track) async {
    final selection = await showSleepTimerSheet(context);
    if (selection == null || !mounted) return;
    // A new choice replaces whatever was armed before.
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepEndTrackId = null;
    switch (selection) {
      case SleepTimerAfter(:final duration):
        _sleepTimer = Timer(duration, () {
          _sleepTimer = null;
          unawaited(ref.read(playerProvider.notifier).pause());
        });
      case SleepTimerAtTrackEnd():
        _sleepEndTrackId = track.id;
    }
  }

  /// Pauses playback when the track armed for the sleep timer is replaced.
  void _onPlayerTrackChanged(String? next) {
    final endTrackId = _sleepEndTrackId;
    if (endTrackId == null || next == endTrackId) return;
    _sleepEndTrackId = null;
    unawaited(ref.read(playerProvider.notifier).pause());
  }

  /// Opens the speed and pitch sheet over the stored settings.
  Future<void> _showPlaybackRate() {
    final notifier = ref.read(settingsProvider.notifier);
    final settings = ref.read(settingsProvider);
    return showPlaybackRateSheet(
      context,
      speed: settings.playbackSpeed,
      pitch: settings.pitch,
      onSpeedChanged: notifier.previewPlaybackSpeed,
      onSpeedChangeEnd: () => unawaited(notifier.persistPlaybackSpeed()),
      onPitchChanged: notifier.previewPitch,
      onPitchChangeEnd: () => unawaited(notifier.persistPitch()),
    );
  }

  /// Opens the album of [track] over the albums section.
  void _openAlbum(Track track) {
    final title = track.album?.trim();
    if (title == null || title.isEmpty) return;
    final id = albumKey(
      albumArtist: track.albumArtist,
      artist: track.artist,
      title: title,
    );
    final tracks = ref.read(libraryProvider).value ?? const <Track>[];
    Album? album;
    for (final candidate in albumsFromTracks(tracks)) {
      if (candidate.id == id) {
        album = candidate;
        break;
      }
    }
    if (album == null) return;
    _panelActions.collapse();
    ref.read(libraryTabProvider.notifier).select(LibraryTab.albums);
    ref.read(libraryOpenDetailProvider.notifier).openAlbum(album);
    context.go('/library');
  }

  /// Opens the artist of [track] over the artists section.
  void _openArtist(Track track) {
    final tracks = ref.read(libraryProvider).value ?? const <Track>[];
    final options = ref.read(libraryViewOptionsProvider);
    final artist = libraryArtistOfTrack(tracks, track, options);
    if (artist == null) return;
    _panelActions.collapse();
    ref.read(libraryTabProvider.notifier).select(LibraryTab.artists);
    ref.read(libraryOpenDetailProvider.notifier).openArtist(artist);
    context.go('/library');
  }

  /// Asks for confirmation and deletes the file of [track] from the device.
  Future<void> _deleteFromPhone(Track track) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteFromPhone),
        content: Text(
          l10n.deleteFromPhoneConfirm(track.title),
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onAccent,
            ),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final toast = AppToast.of(context, ref);
    final result = await ref.read(libraryRepositoryProvider).deleteTracks([
      track,
    ]);
    if (result.failureOrNull != null) {
      await toast.show(l10n.error);
    }
  }

  /// Accent of the playing track's cover, or null while there is none.
  ///
  /// Only watched while the pill follows the cover, so the bar never loads
  /// artwork the listener did not ask for.
  int? _coverAccentArgb() {
    final artworkRef = ref.watch(
      playerProvider.select((state) => state.value?.track?.artworkRef),
    );
    if (artworkRef == null) return null;
    final visual = watchArtworkVisual((
      artworkRef: artworkRef,
      size: ArtworkSize.small,
    ));
    return visual?.accentColorArgb;
  }

  @override
  Widget build(BuildContext context) {
    final storedOrder = ref.watch(
      settingsProvider.select((settings) => settings.navOrder),
    );
    final order = [
      for (final tab in storedOrder)
        if (isAppTabEnabled(tab)) tab,
    ];
    final searchInBar = ref.watch(
      settingsProvider.select((settings) => settings.searchInBarEnabled),
    );
    final pillStyle = ref.watch(
      settingsProvider.select((settings) => settings.activeTabPillStyle),
    );
    final coverAccentArgb = pillStyle == AppTabPillStyle.cover
        ? _coverAccentArgb()
        : null;
    final current = AppTab.values[widget.navigationShell.currentIndex];
    final glow = ref.watch(activeGradientPresetProvider).glow;
    // Rebuild when the mini-player appears or disappears so the reserved space
    // at the bottom is measured again.
    ref.watch(playerProvider.select((state) => state.value?.track != null));
    final trackId = ref.watch(
      playerProvider.select((state) => state.value?.track?.id),
    );
    // Opened files have no library row, so the favorite and playlist actions
    // are hidden instead of writing to a track that does not exist.
    final openedTrack = ref.watch(
      playerProvider.select((state) {
        final track = state.value?.track;
        return track != null && isOpenedTrack(track);
      }),
    );
    // "At the end of this track" pauses when the armed track is replaced.
    ref.listen(
      playerProvider.select((state) => state.value?.track?.id),
      (_, next) => _onPlayerTrackChanged(next),
    );
    // Without a loaded track the heart is not shown, so the provider is only
    // read once something can be favorited.
    final favoriteIds = trackId == null
        ? const <String>{}
        : ref.watch(favoriteTrackIdsProvider).value ?? const <String>{};

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= shellBreakpoint;
        _panelTravel = constraints.maxHeight;

        final base = Column(
          children: [
            // The compact bar reserves the system bottom inset with the
            // navigation bar's own SafeArea. A screen that adds it again
            // leaves a black band between its content and the mini-player.
            Expanded(
              child: wide
                  ? widget.navigationShell
                  : MediaQuery.removePadding(
                      context: context,
                      removeBottom: true,
                      child: widget.navigationShell,
                    ),
            ),
            _bar(
              wide: wide,
              order: order,
              current: current,
              glow: glow,
              pillStyle: pillStyle,
              coverAccentArgb: coverAccentArgb,
              searchInBar: searchInBar,
              trackId: trackId,
              openedTrack: openedTrack,
              isFavorite: trackId != null && favoriteIds.contains(trackId),
            ),
          ],
        );

        final onHome = current == AppTab.home;
        final shell = AnimatedBuilder(
          animation: _panelController,
          builder: (context, child) {
            final t = _panelController.value;
            return PopScope(
              // Back closes the panel first; from any other top-level section
              // it returns to Home instead of leaving the app.
              canPop: t <= 0 && onHome,
              onPopInvokedWithResult: (didPop, _) {
                if (didPop) return;
                if (t > 0) {
                  _panelActions.collapse();
                  return;
                }
                if (!onHome) _select(AppTab.home);
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  child!,
                  if (t > 0)
                    Positioned.fill(
                      child: Transform.translate(
                        offset: Offset(0, _panelTravel * (1 - t)),
                        child: NowPlayingPanel(
                          onDragStart: _onPanelDragStart,
                          onDragUpdate: _onPanelDragUpdate,
                          onDragEnd: _onPanelDragEnd,
                          onDragCancel: _onPanelDragCancel,
                          favoriteTrackIds: favoriteIds,
                          onToggleFavorite: openedTrack
                              ? null
                              : (track) => unawaited(
                                  ref
                                      .read(playlistsProvider.notifier)
                                      .toggleFavorite(track.id),
                                ),
                          onAddToPlaylist: openedTrack
                              ? null
                              : (track) => unawaited(
                                  showAddToPlaylistSheet(context, track),
                                ),
                          onAction: _onMenuAction,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
          child: base,
        );

        if (!wide) {
          return UpdatePrompt(child: Scaffold(body: shell));
        }

        return UpdatePrompt(
          child: Scaffold(
            body: Row(
              children: [
                SafeArea(
                  right: false,
                  child: NavigationRail(
                    leading: const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                      child: TbdPlaceholder(width: 48, height: 48),
                    ),
                    selectedIndex: order.indexOf(current),
                    onDestinationSelected: (index) => _select(order[index]),
                    destinations: [
                      for (final tab in order)
                        NavigationRailDestination(
                          icon: _NavPill(
                            tab: tab,
                            selected: false,
                            width: 180,
                            glow: glow,
                            pillStyle: pillStyle,
                            coverAccentArgb: coverAccentArgb,
                          ),
                          selectedIcon: _NavPill(
                            tab: tab,
                            selected: true,
                            width: 180,
                            glow: glow,
                            pillStyle: pillStyle,
                            coverAccentArgb: coverAccentArgb,
                          ),
                          label: Text(_labelOf(tab, context).toUpperCase()),
                        ),
                    ],
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: shell),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Bottom bar: mini-player plus navigation bar on compact layouts.
  ///
  /// It is a column child, so the space it takes is always its real height
  /// and the fold animates the screen along with it. The panel paints over it
  /// as the last stack child.
  Widget _bar({
    required bool wide,
    required List<AppTab> order,
    required AppTab current,
    required List<RadialGradient> glow,
    required AppTabPillStyle pillStyle,
    required int? coverAccentArgb,
    required bool searchInBar,
    required String? trackId,
    required bool openedTrack,
    required bool isFavorite,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Discover controls the same deck on its own, so the mini-player
        // there would only duplicate the card and take room from it.
        // Fading and shrinking it with the branch fade keeps the bar from
        // jumping while the reserved space collapses with it.
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: current == AppTab.discover ? 0.0 : 1.0),
          duration: AppDurations.branchFade,
          curve: Curves.easeInOut,
          builder: (context, fold, child) => ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: fold,
              child: Opacity(opacity: fold, child: child),
            ),
          ),
          child: MiniPlayer(
            onOpen: _panelActions.expand,
            isFavorite: isFavorite,
            onToggleFavorite: trackId == null || openedTrack
                ? null
                : () => unawaited(
                    ref
                        .read(playlistsProvider.notifier)
                        .toggleFavorite(trackId),
                  ),
            onAddToPlaylist: trackId == null || openedTrack
                ? null
                : _openAddToPlaylist,
          ),
        ),
        if (!wide)
          _AlloyBottomBar(
            tabs: order,
            current: current,
            onSelected: _select,
            onSearch: _openSearch,
            glow: glow,
            pillStyle: pillStyle,
            coverAccentArgb: coverAccentArgb,
            searchEnabled: searchInBar,
          ),
      ],
    );
  }

  /// Opens the library search, switching to its branch when another shows.
  void _openSearch() => context.go('/library/search');

  /// Opens the add-to-playlist sheet for the loaded track.
  void _openAddToPlaylist() {
    final track = ref.read(playerProvider).value?.track;
    if (track == null) return;
    unawaited(showAddToPlaylistSheet(context, track));
  }
}

/// Wraps a branch route so the system back closes the now-playing panel first.
///
/// The shell's own [PopScope] only sees pops that reach the shell page, but
/// `go_router` pops a branch's sub-routes before that, so every branch route
/// needs its own guard. While the panel is open the pop is vetoed and the
/// panel collapses; once it is closed the pop proceeds as usual.
///
/// The panel animation drives the rebuilds, so [PopScope.canPop] never works
/// from a stale value while the panel opens or closes.
Widget panelScope({required Widget child}) {
  return Consumer(
    builder: (context, ref, _) {
      final panel = ref.watch(playerPanelProvider);
      final controller = panel.controller;
      if (controller == null) return child;
      return AnimatedBuilder(
        animation: controller,
        child: child,
        builder: (context, child) => PopScope(
          canPop: controller.value <= 0,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) panel.collapse();
          },
          child: child!,
        ),
      );
    },
  );
}

String _labelOf(AppTab tab, BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return switch (tab) {
    AppTab.home => l10n.homeTitle,
    AppTab.discover => l10n.discoverTitle,
    AppTab.library => l10n.libraryTitle,
    AppTab.downloader => l10n.downloaderTitle,
    AppTab.me => l10n.meTitle,
  };
}

IconData _iconOf(AppTab tab, AppIconSet icons) {
  return switch (tab) {
    AppTab.home => icons.home,
    AppTab.discover => icons.discover,
    AppTab.library => icons.library,
    AppTab.downloader => icons.downloader,
    AppTab.me => icons.me,
  };
}

/// Compact bottom bar: icon-only tabs with a gradient pill that slides
/// between the slots.
class _AlloyBottomBar extends StatelessWidget {
  const new({
    required this.tabs,
    required this.current,
    required this.onSelected,
    required this.onSearch,
    required this.glow,
    required this.pillStyle,
    required this.coverAccentArgb,
    required this.searchEnabled,
  });

  final List<AppTab> tabs;
  final AppTab current;
  final ValueChanged<AppTab> onSelected;

  /// Opens the library search from the magnifier.
  final VoidCallback onSearch;
  final List<RadialGradient> glow;
  final AppTabPillStyle pillStyle;

  /// Cover accent of the playing track; null falls back to the theme accent.
  final int? coverAccentArgb;

  /// Whether the magnifier takes a slot at the end of the bar.
  final bool searchEnabled;

  @override
  Widget build(BuildContext context) {
    final icons = context.icons;
    final l10n = AppLocalizations.of(context);
    final selectedIndex = tabs.indexOf(current);
    final slots = tabs.length + (searchEnabled ? 1 : 0);
    final selectedForeground = _pillForeground(
      context,
      pillStyle,
      coverAccentArgb,
    );

    return SafeArea(
      top: false,
      child: SizedBox(
        height: AppSizing.navBarHeight,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final slot = constraints.maxWidth / slots;
            // Same height the label line takes, so the pill lines up with the
            // icons no matter how the slot is laid out.
            final labelHeight =
                MediaQuery.textScalerOf(context)
                    .scale(AppTextStyles.label.fontSize!) *
                AppTextStyles.label.height!;
            final top =
                (AppSizing.navBarHeight -
                    AppSizing.navPillHeight -
                    AppSpacing.xs -
                    labelHeight) /
                2;

            return Stack(
              alignment: Alignment.center,
              children: [
                AnimatedPositioned(
                  duration: AppDurations.navSlide,
                  curve: Curves.easeOutCubic,
                  left:
                      slot * selectedIndex +
                      (slot - AppSizing.navPillWidth) / 2,
                  top: top,
                  width: AppSizing.navPillWidth,
                  height: AppSizing.navPillHeight,
                  child: ClipRRect(
                    borderRadius: AppRadii.navPill,
                    child: AnimatedSwitcher(
                      duration: AppDurations.navPill,
                      child: _TabPillFill(
                        key: ValueKey(pillStyle),
                        glow: glow,
                        style: pillStyle,
                        coverAccentArgb: coverAccentArgb,
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final tab in tabs)
                      Expanded(
                        child: _BottomTab(
                          label: _labelOf(tab, context),
                          icon: _iconOf(tab, icons),
                          selected: tab == current,
                          selectedForeground: selectedForeground,
                          onTap: () => onSelected(tab),
                        ),
                      ),
                    if (searchEnabled)
                      Expanded(
                        child: _BottomTab(
                          label: l10n.search,
                          icon: icons.search,
                          selected: false,
                          selectedForeground: selectedForeground,
                          onTap: onSearch,
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Fill of the active tab pill in the bar and the sidebar.
class _TabPillFill extends StatelessWidget {
  const new({
    required this.glow,
    required this.style,
    required this.coverAccentArgb,
    super.key,
  });

  final List<RadialGradient> glow;
  final AppTabPillStyle style;

  /// Cover accent of the playing track; null falls back to the theme accent.
  final int? coverAccentArgb;

  @override
  Widget build(BuildContext context) {
    if (style == AppTabPillStyle.iconColors) {
      return PresetGlow(layers: glow, fadeOut: false);
    }
    // The switcher gives its children loose constraints, so the fill has to
    // take the whole pill on its own instead of collapsing to zero.
    final fill = switch (style) {
      AppTabPillStyle.iconColors => AppColors.accent,
      AppTabPillStyle.accent => Theme.of(context).colorScheme.primary,
      AppTabPillStyle.cover =>
        coverAccentArgb == null
            ? Theme.of(context).colorScheme.primary
            : Color(coverAccentArgb!),
    };
    if (style == AppTabPillStyle.cover) {
      return SizedBox.expand(
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: AppGradients.accent(fill)),
        ),
      );
    }
    return SizedBox.expand(child: ColoredBox(color: fill));
  }
}

/// Icon color of the active tab pill, readable on the pill's own fill.
Color _pillForeground(
  BuildContext context,
  AppTabPillStyle style,
  int? coverAccentArgb,
) {
  return switch (style) {
    AppTabPillStyle.iconColors => AppColors.textPrimary,
    AppTabPillStyle.accent => AppColors.onAccent,
    AppTabPillStyle.cover => _onColor(
      coverAccentArgb == null
          ? Theme.of(context).colorScheme.primary
          : Color(coverAccentArgb),
    ),
  };
}

/// Text color that stays readable over [background].
Color _onColor(Color background) {
  return ThemeData.estimateBrightnessForColor(background) == Brightness.dark
      ? AppColors.textPrimary
      : AppColors.onAccent;
}

class _BottomTab extends StatefulWidget {
  const new({
    required this.label,
    required this.icon,
    required this.selected,
    required this.selectedForeground,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;

  /// Color of the icon while the tab is the active one.
  ///
  /// The label sits below the pill, over the bar background, so it keeps the
  /// primary text color even when the pill is the bright accent.
  final Color selectedForeground;
  final VoidCallback onTap;

  @override
  State<_BottomTab> createState() => _BottomTabState();
}

class _BottomTabState extends State<_BottomTab> {
  bool _pressed = false;

  void _setPressed(bool pressed) {
    if (_pressed == pressed) return;
    setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      child: InkWell(
        onTap: widget.onTap,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: AppSizing.navPillWidth,
              height: AppSizing.navPillHeight,
              child: Center(
                child: AnimatedScale(
                  scale: _pressed ? 0.82 : 1,
                  duration: _pressed
                      ? AppDurations.navPress
                      : AppDurations.navPill,
                  curve: Curves.easeOut,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: widget.selected ? 1 : 0),
                    duration: AppDurations.navPill,
                    curve: Curves.easeOutCubic,
                    builder: (context, tint, _) => Icon(
                      widget.icon,
                      size: AppSizing.navIcon,
                      color: Color.lerp(
                        AppColors.textSecondary,
                        widget.selectedForeground,
                        tint,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            AnimatedOpacity(
              duration: AppDurations.navPill,
              opacity: widget.selected ? 1 : 0,
              child: Text(
                widget.label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavPill extends StatelessWidget {
  const new({
    required this.tab,
    required this.selected,
    required this.glow,
    required this.pillStyle,
    required this.coverAccentArgb,
    this.width,
  });

  final AppTab tab;
  final bool selected;
  final List<RadialGradient> glow;
  final AppTabPillStyle pillStyle;

  /// Cover accent of the playing track; null falls back to the theme accent.
  final int? coverAccentArgb;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final foreground = selected
        ? _pillForeground(context, pillStyle, coverAccentArgb)
        : AppColors.textSecondary;

    return AnimatedContainer(
      duration: AppDurations.navPill,
      curve: Curves.easeOut,
      width: width,
      clipBehavior: selected ? Clip.antiAlias : Clip.none,
      decoration: const BoxDecoration(borderRadius: AppRadii.pill),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (selected)
            Positioned.fill(
              child: _TabPillFill(
                glow: glow,
                style: pillStyle,
                coverAccentArgb: coverAccentArgb,
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(_iconOf(tab, context.icons), size: 18, color: foreground),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  _labelOf(tab, context).toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(color: foreground),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
