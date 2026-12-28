import 'dart:async';

import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/album_sort.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/artist_sort.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/domain/track_sort.dart';
import 'package:alloy/features/library/presentation/add_to_playlist_sheet.dart';
import 'package:alloy/features/library/presentation/album_grid.dart';
import 'package:alloy/features/library/presentation/album_screen.dart';
import 'package:alloy/features/library/presentation/artist_list.dart';
import 'package:alloy/features/library/presentation/artist_screen.dart';
import 'package:alloy/features/library/presentation/library_item_actions.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/library_options_sheet.dart';
import 'package:alloy/features/library/presentation/library_selection_header.dart';
import 'package:alloy/features/library/presentation/library_selection_notifier.dart';
import 'package:alloy/features/library/presentation/library_track_list.dart';
import 'package:alloy/features/library/presentation/library_view_options.dart';
import 'package:alloy/features/library/presentation/playlist_screen.dart';
import 'package:alloy/features/library/presentation/playlists_list.dart';
import 'package:alloy/features/library/presentation/playlists_notifier.dart';
import 'package:alloy/features/playlists/domain/playlist.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:alloy/shared/widgets/alphabetical_scrollbar.dart';
import 'package:alloy/shared/widgets/tbd_placeholder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Library screen: browsable tracks, artists and albums.
///
/// Playback callbacks are injected by the router so this feature never imports
/// the player feature's presentation layer.
class LibraryScreen extends ConsumerStatefulWidget {
  /// Creates the library screen.
  const new({
    required this.onPlay,
    required this.onShuffleAll,
    required this.onPlayNext,
    required this.onAddToQueue,
    this.currentTrackId,
    this.isPlaying = false,
    this.closePanelIfOpen,
    super.key,
  });

  /// Opens a track from the list.
  final PlayTracksCallback onPlay;

  /// Starts the whole library in shuffle mode.
  final ShuffleTracksCallback onShuffleAll;

  /// Inserts a track right after the current one.
  final ValueChanged<Track> onPlayNext;

  /// Appends a track to the end of the queue.
  final ValueChanged<Track> onAddToQueue;

  /// Id of the track loaded in the player; its row marks itself.
  final String? currentTrackId;

  /// Whether the loaded track is playing.
  final bool isPlaying;

  /// Closes the now-playing panel when it is open and reports whether it did.
  ///
  /// Injected by the router so back closes the panel before leaving an
  /// artist or album detail, without importing the player's presentation.
  final bool Function()? closePanelIfOpen;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen>
    with TickerProviderStateMixin {
  late List<LibraryTab> _visibleTabs;
  late TabController _tabController;
  final _trackController = ScrollController();
  final _playlistController = ScrollController();
  final _artistController = ScrollController();
  final _albumController = ScrollController();

  /// Counts content changes; keys the cross-fade entries.
  var _contentChange = 0;
  Object? _contentShown;
  var _tabSyncScheduled = false;

  @override
  void initState() {
    super.initState();
    _visibleTabs = _visibleTabsOf(ref.read(libraryViewOptionsProvider));
    _tabController = _createTabController(ref.read(libraryTabProvider));

    // A surface may ask for a playlist before the library is built at all
    // (Favorites on Home). Providers cannot be modified while the tree is
    // building, so the pending request is consumed after the first frame.
    final requested = ref.read(playlistOpenRequestProvider);
    if (requested != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _openPlaylist(requested);
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _trackController.dispose();
    _playlistController.dispose();
    _artistController.dispose();
    _albumController.dispose();
    super.dispose();
  }

  /// Visible library sections of [options], in order.
  List<LibraryTab> _visibleTabsOf(LibraryViewOptions options) {
    return [for (final tab in visibleLibraryTabs(options)) libraryTabOf(tab)];
  }

  TabController _createTabController(LibraryTab selected) {
    final index = _visibleTabs.indexOf(selected);
    return TabController(
      length: _visibleTabs.length,
      vsync: this,
      initialIndex: index < 0 ? 0 : index,
    )..addListener(_syncSelectedTab);
  }

  bool _sameTabs(List<LibraryTab> left, List<LibraryTab> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }

  /// Reconciles the tab bar with [options] after the current frame, because
  /// the options can change from a sheet while this screen is still built.
  void _scheduleTabSync(LibraryViewOptions options) {
    if (_tabSyncScheduled) return;
    final next = _visibleTabsOf(options);
    if (_sameTabs(next, _visibleTabs)) return;
    _tabSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tabSyncScheduled = false;
      if (!mounted) return;
      _applyVisibleTabs(_visibleTabsOf(ref.read(libraryViewOptionsProvider)));
    });
  }

  void _applyVisibleTabs(List<LibraryTab> next) {
    if (_sameTabs(next, _visibleTabs)) return;
    final previous = _tabController;
    final selected = ref.read(libraryTabProvider);
    final target = next.contains(selected) ? selected : next.first;
    final controller = TabController(
      length: next.length,
      vsync: this,
      initialIndex: next.indexOf(target),
    )..addListener(_syncSelectedTab);
    setState(() {
      _visibleTabs = next;
      _tabController = controller;
    });
    // The old controller stays alive until the frame that swaps it rebuilds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      previous
        ..removeListener(_syncSelectedTab)
        ..dispose();
    });
    if (target != selected) {
      ref.read(libraryTabProvider.notifier).select(target);
    }
  }

  /// Mirrors the section reached by a tap or a swipe into the provider.
  void _syncSelectedTab() {
    final tab = _visibleTabs[_tabController.index];
    if (ref.read(libraryTabProvider) != tab) {
      ref.read(libraryTabProvider.notifier).select(tab);
    }
  }

  /// Options currently chosen for the library.
  LibraryViewOptions get _options => ref.read(libraryViewOptionsProvider);

  /// Closes the open detail and returns to the section tabs.
  void _closeDetail() {
    ref.read(libraryOpenDetailProvider.notifier).clear();
  }

  /// Selects [tab] behind the detail, so closing it reveals that section.
  void _selectTab(LibraryTab tab) {
    final target = _visibleTabs.contains(tab) ? tab : _visibleTabs.first;
    ref.read(libraryTabProvider.notifier).select(target);
    final index = _visibleTabs.indexOf(target);
    if (_tabController.index != index) _tabController.animateTo(index);
  }

  /// Opens [playlist] with the playlists section selected behind it.
  void _openPlaylist(Playlist playlist) {
    _selectTab(LibraryTab.playlists);
    ref.read(libraryOpenDetailProvider.notifier).openPlaylist(playlist);
    ref.read(playlistOpenRequestProvider.notifier).request(null);
  }

  /// Opens [artist] with the artists section selected behind it.
  void _openArtist(Artist artist) {
    _selectTab(LibraryTab.artists);
    ref.read(libraryOpenDetailProvider.notifier).openArtist(artist);
  }

  /// Opens [album] with the albums section selected behind it.
  void _openAlbum(Album album) {
    _selectTab(LibraryTab.albums);
    ref.read(libraryOpenDetailProvider.notifier).openAlbum(album);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(playlistOpenRequestProvider, (previous, next) {
      if (next != null) _openPlaylist(next);
    });

    final l10n = AppLocalizations.of(context);
    final tracks = ref.watch(libraryProvider);
    final options = ref.watch(libraryViewOptionsProvider);
    _scheduleTabSync(options);
    final playCounts =
        ref.watch(libraryPlayCountsProvider).value ?? const <String, int>{};
    final progress = ref.watch(scanProgressProvider).value;
    final scanning = progress != null && !progress.isComplete;
    final notifier = ref.read(libraryProvider.notifier);
    final library = tracks.value ?? const <Track>[];
    final detail = ref.watch(libraryOpenDetailProvider);
    final selectedTab = ref.watch(libraryTabProvider);
    final tab = _visibleTabs.contains(selectedTab)
        ? selectedTab
        : _visibleTabs.first;
    final section =
        ref.watch(librarySelectionProvider)[tab] ?? const LibrarySectionState();
    final selecting = section.selected.isNotEmpty;
    final selectionTracks = selecting
        ? _tracksOfTab(tab, section.selected, library)
        : const <Track>[];
    final single = section.selected.length == 1;
    final singleTrack = selecting && single && tab == LibraryTab.tracks
        ? _singleOf(library, section.selected, (track) => track.id)
        : null;
    final singleArtist = selecting && single && tab == LibraryTab.artists
        ? _singleOf(
            libraryArtists(library, options),
            section.selected,
            (artist) => artist.id,
          )
        : null;
    final singleAlbum = selecting && single && tab == LibraryTab.albums
        ? _singleOf(
            albumsFromTracks(library),
            section.selected,
            (album) => album.id,
          )
        : null;

    // Fresh key per visible content: the cross-fade keeps the old copy while
    // it fades out, and a repeated identity (tabs > detail > tabs > another
    // detail) would otherwise put two entries with the same key in its stack.
    final identity = switch (detail) {
      LibraryArtistDetail(:final artist) => 'artist:${artist.id}',
      LibraryAlbumDetail(:final album) => 'album:${album.id}',
      LibraryPlaylistDetail(:final playlist) => 'playlist:${playlist.id}',
      null => 'tabs',
    };
    if (identity != _contentShown) {
      _contentShown = identity;
      _contentChange += 1;
    }
    final contentKey = ValueKey('library-content-$_contentChange');

    final Widget content;
    if (detail case LibraryArtistDetail(:final artist)) {
      content = _DetailScope(
        key: contentKey,
        onBack: _closeDetail,
        closePanelIfOpen: widget.closePanelIfOpen,
        child: ArtistScreen(
          artist: artist,
          tracks: library,
          options: options,
          onBack: _closeDetail,
          onPlay: widget.onPlay,
          onShuffleAll: widget.onShuffleAll,
          onPlayNext: widget.onPlayNext,
          onAddToQueue: widget.onAddToQueue,
          onOpenAlbum: _openAlbum,
        ),
      );
    } else if (detail case LibraryAlbumDetail(:final album)) {
      content = _DetailScope(
        key: contentKey,
        onBack: _closeDetail,
        closePanelIfOpen: widget.closePanelIfOpen,
        child: AlbumScreen(
          album: album,
          tracks: library,
          onBack: _closeDetail,
          onPlay: widget.onPlay,
          onShuffleAll: widget.onShuffleAll,
          onPlayNext: widget.onPlayNext,
          onAddToQueue: widget.onAddToQueue,
          currentTrackId: widget.currentTrackId,
          isPlaying: widget.isPlaying,
        ),
      );
    } else if (detail case LibraryPlaylistDetail(:final playlist)) {
      content = _DetailScope(
        key: contentKey,
        onBack: _closeDetail,
        closePanelIfOpen: widget.closePanelIfOpen,
        child: PlaylistScreen(
          playlist: playlist,
          onBack: _closeDetail,
          onPlay: widget.onPlay,
          onShuffleAll: widget.onShuffleAll,
          onPlayNext: widget.onPlayNext,
          onAddToQueue: widget.onAddToQueue,
          currentTrackId: widget.currentTrackId,
          isPlaying: widget.isPlaying,
        ),
      );
    } else {
      // Keeps the bar in sync when another surface selects a section.
      ref.listen(libraryTabProvider, (previous, next) {
        if (_tabController.indexIsChanging) return;
        final index = _visibleTabs.indexOf(next);
        final target = index < 0 ? 0 : index;
        if (_tabController.index != target) {
          _tabController.animateTo(target);
        }
      });

      content = SafeArea(
        key: contentKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (selecting)
              LibrarySelectionHeader(
                tab: tab,
                count: section.selected.length,
                allFavorite:
                    selectionTracks.isNotEmpty &&
                    selectionTracks.every((track) => track.isFavorite),
                track: singleTrack,
                artist: singleArtist,
                album: singleAlbum,
                onAction: (action) => unawaited(
                  _onSelectionAction(action, tab, section.selected, library),
                ),
                onClose: () => ref
                    .read(librarySelectionProvider.notifier)
                    .clearSelection(tab),
                onSelectAll: () => _selectAll(tab, library),
              )
            else
              AlloyPageHeader(
                title: l10n.libraryTitle,
                actions: [
                  IconButton(
                    onPressed: () =>
                        unawaited(showLibraryOptionsSheet(context, tab)),
                    tooltip: l10n.libraryOptions,
                    icon: _LibraryOptionsIcon(tab: tab),
                  ),
                  IconButton(
                    onPressed: () => context.push('/library/search'),
                    tooltip: l10n.search,
                    icon: Icon(context.icons.search),
                  ),
                  PopupMenuButton<_LibraryAction>(
                    icon: Icon(context.icons.more),
                    tooltip: l10n.moreOptions,
                    onSelected: (action) {
                      switch (action) {
                        case _LibraryAction.rescan:
                          unawaited(notifier.triggerScan());
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: _LibraryAction.rescan,
                        child: Row(
                          children: [
                            Icon(
                              context.icons.refresh,
                              size: 18,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(l10n.rescanLibrary),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              indicatorColor: AppColors.textPrimary,
              dividerColor: Colors.transparent,
              labelColor: AppColors.textPrimary,
              unselectedLabelColor: AppColors.textMuted,
              labelStyle: AppTextStyles.action.copyWith(
                fontSize: options.tabSize.fontSize,
              ),
              unselectedLabelStyle: AppTextStyles.action.copyWith(
                fontSize: options.tabSize.fontSize,
              ),
              tabs: [
                for (final tab in _visibleTabs)
                  Tab(text: _tabLabel(l10n, tab).toUpperCase()),
              ],
              onTap: (index) {
                ref
                    .read(libraryTabProvider.notifier)
                    .select(_visibleTabs[index]);
              },
            ),
            if (scanning) const _ScanBanner(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: _tabBodies(tracks, library, options, playCounts),
              ),
            ),
          ],
        ),
      );
    }

    // Cross-fades between the section tabs and an open detail (and between
    // details) so entering and leaving one never snaps.
    return AnimatedSwitcher(
      duration: AppDurations.branchFade,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(
          begin: const Offset(0, 0.015),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: content,
    );
  }

  /// Bodies of the visible library tabs, in bar order.
  List<Widget> _tabBodies(
    AsyncValue<List<Track>> tracks,
    List<Track> library,
    LibraryViewOptions options,
    Map<String, int> playCounts,
  ) {
    return [
      for (final tab in _visibleTabs)
        switch (tab) {
          LibraryTab.tracks => _tracksBody(tracks, options, playCounts),
          LibraryTab.playlists => AlphabeticalScrollbar<Playlist>(
            controller: _playlistController,
            items: ref.watch(sortedPlaylistsProvider),
            initialOf: _playlistInitial,
            child: PlaylistsList(
              onOpen: _openPlaylist,
              controller: _playlistController,
            ),
          ),
          LibraryTab.artists => _ArtistsBody(
            tracks: library,
            options: options,
            playCounts: playCounts,
            onOpen: _openArtist,
            controller: _artistController,
          ),
          LibraryTab.albums => _AlbumsBody(
            tracks: library,
            options: options,
            playCounts: playCounts,
            onOpen: _openAlbum,
            controller: _albumController,
          ),
        },
    ];
  }

  Widget _tracksBody(
    AsyncValue<List<Track>> tracks,
    LibraryViewOptions options,
    Map<String, int> playCounts,
  ) {
    final notifier = ref.read(libraryProvider.notifier);

    return switch (tracks) {
      AsyncValue(hasError: true) => _ErrorState(
        onRetry: () => ref.invalidate(libraryProvider),
      ),
      AsyncValue(hasValue: true, :final value?) when value.isEmpty =>
        _EmptyState(onChooseFolder: () => unawaited(notifier.scanFolder())),
      AsyncValue(:final value?) => _trackList(
        sortTracks(value, options.tracksSort, playCounts: playCounts),
        options,
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  Widget _trackList(List<Track> sorted, LibraryViewOptions options) {
    // Pinned tracks sit on top of the list; the chosen order survives below
    // them.
    final ordered = [
      for (final track in sorted)
        if (track.isPinned) track,
      for (final track in sorted)
        if (!track.isPinned) track,
    ];
    final selectedIds = ref.watch(
      librarySelectionProvider.select(
        (sections) => sections[LibraryTab.tracks]?.selected ?? const <String>{},
      ),
    );

    return AlphabeticalScrollbar<Track>(
      controller: _trackController,
      items: ordered,
      initialOf: (track) => track.title,
      child: LibraryTrackList(
        tracks: ordered,
        onPlay: widget.onPlay,
        onShuffleAll: widget.onShuffleAll,
        onPlayNext: widget.onPlayNext,
        onAddToQueue: widget.onAddToQueue,
        controller: _trackController,
        showDuration: options.showDuration,
        currentTrackId: widget.currentTrackId,
        isPlaying: widget.isPlaying,
        selectedIds: selectedIds,
        onToggleSelection: (track) => ref
            .read(librarySelectionProvider.notifier)
            .toggleSelection(LibraryTab.tracks, track.id),
      ),
    );
  }

  /// Marks every item of [tab] in the selection mode.
  void _selectAll(LibraryTab tab, List<Track> library) {
    ref
        .read(librarySelectionProvider.notifier)
        .selectAll(tab, _idsOfTab(tab, library));
  }

  /// Runs the action chosen in the selection header.
  Future<void> _onSelectionAction(
    LibrarySelectionAction action,
    LibraryTab tab,
    Set<String> selected,
    List<Track> library,
  ) async {
    final tracks = _tracksOfTab(tab, selected, library);
    if (tracks.isEmpty) return;

    switch (action) {
      case LibrarySelectionAction.play:
        widget.onPlay(tracks, 0);
      case LibrarySelectionAction.playNext:
        // Inserted one by one after the current track, so walking backwards
        // keeps the list order.
        tracks.reversed.forEach(widget.onPlayNext);
      case LibrarySelectionAction.addToQueue:
        tracks.forEach(widget.onAddToQueue);
      case LibrarySelectionAction.addToPlaylist:
        unawaited(showTracksAddToPlaylistSheet(context, tracks));
      case LibrarySelectionAction.toggleFavorite:
        await _toggleFavorite(tracks);
      case LibrarySelectionAction.viewArtist:
        _viewArtistOfSelection(tab, selected, library);
      case LibrarySelectionAction.viewAlbum:
        _viewAlbumOfSelection(selected, library);
      case LibrarySelectionAction.edit:
        _editSelection(tab, selected, library);
      case LibrarySelectionAction.hideFromStatistics:
        await hideTracks(context, ref, tracks, library: false);
      case LibrarySelectionAction.hideFromLibrary:
        await hideTracks(context, ref, tracks, library: true);
      case LibrarySelectionAction.pinOnTop:
        await _pinSelection(tab, selected, tracks);
      case LibrarySelectionAction.delete:
        await _deleteSelection(tab, selected, library);
    }
  }

  /// Marks or unmarks every marked track as favorite, as a group.
  Future<void> _toggleFavorite(List<Track> tracks) async {
    final favorite = !tracks.every((track) => track.isFavorite);
    final notifier = ref.read(playlistsProvider.notifier);
    for (final track in tracks) {
      if (track.isFavorite == favorite) continue;
      await notifier.toggleFavorite(track.id);
    }
  }

  /// Pins or unpins the marked items on top of their section.
  Future<void> _pinSelection(
    LibraryTab tab,
    Set<String> selected,
    List<Track> tracks,
  ) async {
    if (tab == LibraryTab.tracks) {
      final pin = !tracks.every((track) => track.isPinned);
      final repository = ref.read(libraryRepositoryProvider);
      for (final track in tracks) {
        await repository.setTrackPinned(track.id, pin);
      }
      return;
    }
    final notifier = ref.read(librarySelectionProvider.notifier);
    final pin = !selected.every((id) => notifier.isPinned(tab, id));
    notifier.setPinned(tab, selected, pin);
  }

  /// Opens the artist behind the single marked album or track.
  void _viewArtistOfSelection(
    LibraryTab tab,
    Set<String> selected,
    List<Track> library,
  ) {
    final name = switch (tab) {
      LibraryTab.tracks => _singleOf(
        library,
        selected,
        (track) => track.id,
      )?.artist,
      LibraryTab.albums => _singleOf(
        albumsFromTracks(library),
        selected,
        (album) => album.id,
      )?.artist,
      _ => null,
    }?.trim();
    if (name == null || name.isEmpty) return;

    final id = artistKey(name);
    for (final artist in libraryArtists(library, _options)) {
      if (artist.id == id) {
        _openArtist(artist);
        return;
      }
    }
  }

  /// Opens the album behind the single marked track.
  void _viewAlbumOfSelection(Set<String> selected, List<Track> library) {
    final track = _singleOf(library, selected, (track) => track.id);
    final title = track?.album?.trim();
    if (title == null || title.isEmpty) return;

    final id = albumKey(
      albumArtist: track!.albumArtist,
      artist: track.artist,
      title: title,
    );
    for (final album in albumsFromTracks(library)) {
      if (album.id == id) {
        _openAlbum(album);
        return;
      }
    }
  }

  /// Opens the editor of the single marked item.
  void _editSelection(
    LibraryTab tab,
    Set<String> selected,
    List<Track> library,
  ) {
    switch (tab) {
      case LibraryTab.tracks:
        final track = _singleOf(library, selected, (track) => track.id);
        if (track != null) unawaited(context.push('/track-edit', extra: track));
      case LibraryTab.artists:
        final artist = _singleOf(
          libraryArtists(library, _options),
          selected,
          (artist) => artist.id,
        );
        if (artist != null) {
          unawaited(context.push('/artist-edit', extra: artist));
        }
      case LibraryTab.albums:
        final album = _singleOf(
          albumsFromTracks(library),
          selected,
          (album) => album.id,
        );
        if (album != null) unawaited(context.push('/album-edit', extra: album));
      case LibraryTab.playlists:
        break;
    }
  }

  /// Asks for confirmation and deletes the tracks of the marked items.
  Future<void> _deleteSelection(
    LibraryTab tab,
    Set<String> selected,
    List<Track> library,
  ) async {
    final l10n = AppLocalizations.of(context);
    final tracks = _tracksOfTab(tab, selected, library);
    if (tracks.isEmpty) return;

    final deleted = await confirmDeleteTracks(
      context,
      ref,
      tracks: tracks,
      message: _deleteMessage(l10n, tab, selected, library, tracks.length),
    );
    if (deleted && mounted) {
      ref.read(librarySelectionProvider.notifier).clearSelection(tab);
    }
  }

  /// Confirmation body for the marked items of [tab].
  String _deleteMessage(
    AppLocalizations l10n,
    LibraryTab tab,
    Set<String> selected,
    List<Track> library,
    int count,
  ) {
    if (selected.length == 1) {
      switch (tab) {
        case LibraryTab.artists:
          final artist = _singleOf(
            libraryArtists(library, _options),
            selected,
            (artist) => artist.id,
          );
          if (artist != null) {
            return l10n.deleteArtistConfirm(count, artist.name);
          }
        case LibraryTab.albums:
          final album = _singleOf(
            albumsFromTracks(library),
            selected,
            (album) => album.id,
          );
          if (album != null) {
            return l10n.deleteAlbumConfirm(count, album.title);
          }
        case LibraryTab.tracks:
        case LibraryTab.playlists:
          break;
      }
    }
    return l10n.deleteSelectionConfirm(count);
  }

  /// The only item of [items] marked in [selected], when exactly one is.
  T? _singleOf<T>(
    List<T> items,
    Set<String> selected,
    String Function(T) idOf,
  ) {
    if (selected.length != 1) return null;
    for (final item in items) {
      if (selected.contains(idOf(item))) return item;
    }
    return null;
  }

  /// Ids of every item shown by [tab].
  List<String> _idsOfTab(LibraryTab tab, List<Track> library) {
    return switch (tab) {
      LibraryTab.tracks => [for (final track in library) track.id],
      LibraryTab.artists => [
        for (final artist in libraryArtists(library, _options)) artist.id,
      ],
      LibraryTab.albums => [
        for (final album in albumsFromTracks(library)) album.id,
      ],
      LibraryTab.playlists => const [],
    };
  }

  /// Tracks behind the marked ids of [tab].
  List<Track> _tracksOfTab(
    LibraryTab tab,
    Set<String> ids,
    List<Track> library,
  ) {
    return switch (tab) {
      LibraryTab.tracks => [
        for (final track in library)
          if (ids.contains(track.id)) track,
      ],
      LibraryTab.artists => [
        for (final artist in libraryArtists(library, _options))
          if (ids.contains(artist.id))
            ...libraryArtistTracks(library, artist, _options),
      ],
      LibraryTab.albums => [
        for (final album in albumsFromTracks(library))
          if (ids.contains(album.id)) ...albumTracks(library, album),
      ],
      LibraryTab.playlists => const <Track>[],
    };
  }
}

/// Turns the system back gesture into leaving a detail before the branch.
///
/// While the now-playing panel is open the same gesture closes the panel
/// first and keeps the detail. The panel is reached through the callback the
/// router injects, so this feature never imports the player's presentation.
class _DetailScope extends StatelessWidget {
  const new({
    super.key,
    required this.onBack,
    required this.child,
    this.closePanelIfOpen,
  });

  final VoidCallback onBack;
  final Widget child;

  /// Closes the now-playing panel when it is open; true when it did.
  final bool Function()? closePanelIfOpen;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (closePanelIfOpen?.call() ?? false) return;
        onBack();
      },
      child: child,
    );
  }
}

class _ArtistsBody extends ConsumerWidget {
  const new({
    required this.tracks,
    required this.options,
    required this.playCounts,
    required this.onOpen,
    required this.controller,
  });

  final List<Track> tracks;
  final LibraryViewOptions options;
  final Map<String, int> playCounts;
  final ValueChanged<Artist> onOpen;
  final ScrollController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pinned = ref.watch(
      librarySelectionProvider.select(
        (sections) => sections[LibraryTab.artists]?.pinned ?? const <String>{},
      ),
    );
    final artists = sortArtists(
      libraryArtists(tracks, options),
      options.artistsSort,
      tracks: tracks,
      playCounts: playCounts,
      groupBy: options.artistsGroupBy,
      splitCollaborations: options.splitCollaborations,
    );
    if (artists.isEmpty) return const _NothingHere();
    final ordered = [
      for (final artist in artists)
        if (pinned.contains(artist.id)) artist,
      for (final artist in artists)
        if (!pinned.contains(artist.id)) artist,
    ];
    return AlphabeticalScrollbar<Artist>(
      controller: controller,
      items: ordered,
      initialOf: (artist) => artist.name,
      child: ArtistList(
        artists: ordered,
        view: options.artistsView,
        onOpen: onOpen,
        controller: controller,
      ),
    );
  }
}

class _AlbumsBody extends ConsumerWidget {
  const new({
    required this.tracks,
    required this.options,
    required this.playCounts,
    required this.onOpen,
    required this.controller,
  });

  final List<Track> tracks;
  final LibraryViewOptions options;
  final Map<String, int> playCounts;
  final ValueChanged<Album> onOpen;
  final ScrollController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pinned = ref.watch(
      librarySelectionProvider.select(
        (sections) => sections[LibraryTab.albums]?.pinned ?? const <String>{},
      ),
    );
    final albums = sortAlbums(
      albumsFromTracks(tracks),
      options.albumsSort,
      tracks: tracks,
      playCounts: playCounts,
    );
    if (albums.isEmpty) return const _NothingHere();
    final ordered = [
      for (final album in albums)
        if (pinned.contains(album.id)) album,
      for (final album in albums)
        if (!pinned.contains(album.id)) album,
    ];
    return AlphabeticalScrollbar<Album>(
      controller: controller,
      items: ordered,
      initialOf: (album) => album.title,
      child: AlbumGrid(
        albums: ordered,
        view: options.albumsView,
        columns: options.albumsColumns,
        onOpen: onOpen,
        controller: controller,
      ),
    );
  }
}

/// Empty artists and albums tabs: the tracks have no tag for the section.
class _NothingHere extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Center(
      child: Text(
        l10n.noTracksFound,
        style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
      ),
    );
  }
}

String _playlistInitial(Playlist playlist) => playlist.name;

/// Header options icon: the sort arrow with a badge of [tab] at its lower
/// right, as in the visual references.
class _LibraryOptionsIcon extends StatelessWidget {
  const new({required this.tab});

  final LibraryTab tab;

  @override
  Widget build(BuildContext context) {
    final icons = context.icons;
    final badge = switch (tab) {
      LibraryTab.tracks => icons.track,
      LibraryTab.playlists => icons.queue,
      LibraryTab.artists => icons.artist,
      LibraryTab.albums => icons.album,
    };

    return SizedBox(
      width: 24,
      height: 24,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: Icon(icons.sort, size: 24)),
          Positioned(
            right: 0,
            bottom: 0,
            child: ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: SizedBox(
                width: 12,
                height: 13,
                child: Icon(badge, size: 10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _tabLabel(AppLocalizations l10n, LibraryTab tab) {
  return switch (tab) {
    LibraryTab.tracks => l10n.libraryTracks,
    LibraryTab.playlists => l10n.libraryPlaylists,
    LibraryTab.artists => l10n.libraryArtists,
    LibraryTab.albums => l10n.libraryAlbums,
  };
}

class _ScanBanner extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(scanProgressProvider).value;
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              progress == null || progress.filesFound == 0
                  ? l10n.scanning
                  : '${l10n.scanning} ${progress.filesRead}/${progress.filesFound}',
              style: AppTextStyles.label.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const new({required this.onChooseFolder});

  final VoidCallback onChooseFolder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const TbdPlaceholder(width: 132, height: 132),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.noTracksFound, style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: onChooseFolder,
              icon: Icon(context.icons.folder),
              label: Text(l10n.chooseFolder),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const new({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(context.icons.error, color: AppColors.error, size: 32),
                const SizedBox(height: AppSpacing.md),
                Text(l10n.error, style: AppTextStyles.title),
                const SizedBox(height: AppSpacing.md),
                TextButton.icon(
                  onPressed: onRetry,
                  icon: Icon(context.icons.refresh),
                  label: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _LibraryAction { rescan }
