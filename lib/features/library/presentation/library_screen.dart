import 'dart:async';

import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/domain/track_sort.dart';
import 'package:alloy/features/library/presentation/album_grid.dart';
import 'package:alloy/features/library/presentation/album_screen.dart';
import 'package:alloy/features/library/presentation/artist_list.dart';
import 'package:alloy/features/library/presentation/artist_screen.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/library_options_sheet.dart';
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
    this.currentTrackId,
    this.isPlaying = false,
    this.closePanelIfOpen,
    super.key,
  });

  /// Opens a track from the list.
  final PlayTracksCallback onPlay;

  /// Starts the whole library in shuffle mode.
  final ShuffleTracksCallback onShuffleAll;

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
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _trackController = ScrollController();
  final _playlistController = ScrollController();
  final _artistController = ScrollController();
  final _albumController = ScrollController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: LibraryTab.values.length,
      vsync: this,
      initialIndex: LibraryTab.values.indexOf(ref.read(libraryTabProvider)),
    )..addListener(_syncSelectedTab);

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

  /// Mirrors the section reached by a tap or a swipe into the provider.
  void _syncSelectedTab() {
    final tab = LibraryTab.values[_tabController.index];
    if (ref.read(libraryTabProvider) != tab) {
      ref.read(libraryTabProvider.notifier).select(tab);
    }
  }

  /// Closes the open detail and returns to the section tabs.
  void _closeDetail() {
    ref.read(libraryOpenDetailProvider.notifier).clear();
  }

  /// Selects [tab] behind the detail, so closing it reveals that section.
  void _selectTab(LibraryTab tab) {
    ref.read(libraryTabProvider.notifier).select(tab);
    final index = LibraryTab.values.indexOf(tab);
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
    final progress = ref.watch(scanProgressProvider).value;
    final scanning = progress != null && !progress.isComplete;
    final notifier = ref.read(libraryProvider.notifier);
    final searchActive = ref.watch(librarySearchActiveProvider);
    final query = ref.watch(librarySearchQueryProvider);
    final library = tracks.value ?? const <Track>[];
    final detail = ref.watch(libraryOpenDetailProvider);

    final Widget content;
    if (detail case LibraryArtistDetail(:final artist)) {
      content = _DetailScope(
        key: ValueKey('library-artist-${artist.id}'),
        onBack: _closeDetail,
        closePanelIfOpen: widget.closePanelIfOpen,
        child: ArtistScreen(
          artist: artist,
          tracks: library,
          onBack: _closeDetail,
          onPlay: widget.onPlay,
          onShuffleAll: widget.onShuffleAll,
          onOpenAlbum: _openAlbum,
        ),
      );
    } else if (detail case LibraryAlbumDetail(:final album)) {
      content = _DetailScope(
        key: ValueKey('library-album-${album.id}'),
        onBack: _closeDetail,
        closePanelIfOpen: widget.closePanelIfOpen,
        child: AlbumScreen(
          album: album,
          tracks: library,
          onBack: _closeDetail,
          onPlay: widget.onPlay,
          onShuffleAll: widget.onShuffleAll,
          currentTrackId: widget.currentTrackId,
          isPlaying: widget.isPlaying,
        ),
      );
    } else if (detail case LibraryPlaylistDetail(:final playlist)) {
      content = _DetailScope(
        key: ValueKey('library-playlist-${playlist.id}'),
        onBack: _closeDetail,
        closePanelIfOpen: widget.closePanelIfOpen,
        child: PlaylistScreen(
          playlist: playlist,
          onBack: _closeDetail,
          onPlay: widget.onPlay,
          onShuffleAll: widget.onShuffleAll,
          currentTrackId: widget.currentTrackId,
          isPlaying: widget.isPlaying,
        ),
      );
    } else {
      // Keeps the bar in sync when another surface selects a section.
      ref.listen(libraryTabProvider, (previous, next) {
        if (_tabController.indexIsChanging) return;
        final index = LibraryTab.values.indexOf(next);
        if (_tabController.index != index) {
          _tabController.animateTo(index);
        }
      });

      content = SafeArea(
        key: const ValueKey('library-tabs'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AlloyPageHeader(
              title: l10n.libraryTitle,
              center: searchActive ? const _LibrarySearchField() : null,
              actions: [
                IconButton(
                  onPressed: () => _showOptions(context),
                  tooltip: l10n.libraryOptions,
                  icon: Icon(context.icons.sort),
                ),
                IconButton(
                  onPressed: () => _toggleSearch(ref),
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
              labelStyle: AppTextStyles.action,
              unselectedLabelStyle: AppTextStyles.action,
              tabs: [
                for (final tab in LibraryTab.values)
                  Tab(text: _tabLabel(l10n, tab).toUpperCase()),
              ],
              onTap: (index) {
                ref
                    .read(libraryTabProvider.notifier)
                    .select(LibraryTab.values[index]);
              },
            ),
            if (scanning) const _ScanBanner(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _tracksBody(tracks, options, query),
                  AlphabeticalScrollbar<Playlist>(
                    controller: _playlistController,
                    items:
                        ref.watch(playlistsProvider).value ??
                        const <Playlist>[],
                    initialOf: _playlistInitial,
                    child: PlaylistsList(
                      onOpen: _openPlaylist,
                      controller: _playlistController,
                    ),
                  ),
                  _ArtistsBody(
                    tracks: library,
                    onOpen: _openArtist,
                    controller: _artistController,
                  ),
                  _AlbumsBody(
                    tracks: library,
                    onOpen: _openAlbum,
                    controller: _albumController,
                  ),
                ],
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

  Widget _tracksBody(
    AsyncValue<List<Track>> tracks,
    LibraryViewOptions options,
    String query,
  ) {
    final notifier = ref.read(libraryProvider.notifier);

    return switch (tracks) {
      AsyncValue(hasError: true) => _ErrorState(
        onRetry: () => ref.invalidate(libraryProvider),
      ),
      AsyncValue(hasValue: true, :final value?) when value.isEmpty =>
        _EmptyState(onChooseFolder: () => unawaited(notifier.scanFolder())),
      AsyncValue(:final value?) => _trackList(
        sortTracks(value, options.sort),
        options,
        query,
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  Widget _trackList(
    List<Track> sorted,
    LibraryViewOptions options,
    String query,
  ) {
    final filtered = _filterTracks(sorted, query);
    if (filtered.isEmpty && query.trim().isNotEmpty) {
      return const _NoResultsState();
    }

    return AlphabeticalScrollbar<Track>(
      controller: _trackController,
      items: filtered,
      initialOf: (track) => track.title,
      child: LibraryTrackList(
        tracks: filtered,
        onPlay: widget.onPlay,
        onShuffleAll: widget.onShuffleAll,
        controller: _trackController,
        showDuration: options.showDuration,
        currentTrackId: widget.currentTrackId,
        isPlaying: widget.isPlaying,
      ),
    );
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

void _showOptions(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (context) => const LibraryOptionsSheet(),
  );
}

void _toggleSearch(WidgetRef ref) {
  final active = ref.read(librarySearchActiveProvider);
  if (active) {
    ref.read(librarySearchQueryProvider.notifier).updateQuery('');
  }
  ref.read(librarySearchActiveProvider.notifier).setActive(!active);
}

/// Case-insensitive match of a query in the title, artist or album.
List<Track> _filterTracks(List<Track> tracks, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return tracks;

  return [
    for (final track in tracks)
      if (track.title.toLowerCase().contains(needle) ||
          (track.artist?.toLowerCase().contains(needle) ?? false) ||
          (track.album?.toLowerCase().contains(needle) ?? false))
        track,
  ];
}

class _ArtistsBody extends StatelessWidget {
  const new({
    required this.tracks,
    required this.onOpen,
    required this.controller,
  });

  final List<Track> tracks;
  final ValueChanged<Artist> onOpen;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final artists = artistsFromTracks(tracks);
    if (artists.isEmpty) return const _NothingHere();
    return AlphabeticalScrollbar<Artist>(
      controller: controller,
      items: artists,
      initialOf: (artist) => artist.name,
      child: ArtistList(
        artists: artists,
        onOpen: onOpen,
        controller: controller,
      ),
    );
  }
}

class _AlbumsBody extends StatelessWidget {
  const new({
    required this.tracks,
    required this.onOpen,
    required this.controller,
  });

  final List<Track> tracks;
  final ValueChanged<Album> onOpen;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final albums = albumsFromTracks(tracks);
    if (albums.isEmpty) return const _NothingHere();
    return AlphabeticalScrollbar<Album>(
      controller: controller,
      items: albums,
      initialOf: (album) => album.title,
      child: AlbumGrid(albums: albums, onOpen: onOpen, controller: controller),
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

class _LibrarySearchField extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_LibrarySearchField> createState() =>
      _LibrarySearchFieldState();
}

class _LibrarySearchFieldState extends ConsumerState<_LibrarySearchField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(librarySearchQueryProvider),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _close() {
    _controller.clear();
    ref.read(librarySearchQueryProvider.notifier).updateQuery('');
    ref.read(librarySearchActiveProvider.notifier).setActive(false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return TextField(
      controller: _controller,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onChanged: (value) =>
          ref.read(librarySearchQueryProvider.notifier).updateQuery(value),
      style: AppTextStyles.title.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(
        isDense: true,
        border: InputBorder.none,
        hintText: l10n.searchHint,
        hintStyle: AppTextStyles.body.copyWith(color: AppColors.textMuted),
        suffixIcon: IconButton(
          onPressed: _close,
          tooltip: l10n.close,
          icon: Icon(context.icons.close, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

String _playlistInitial(Playlist playlist) => playlist.name;

String _tabLabel(AppLocalizations l10n, LibraryTab tab) {
  return switch (tab) {
    LibraryTab.tracks => l10n.libraryTracks,
    LibraryTab.playlists => l10n.libraryPlaylists,
    LibraryTab.artists => l10n.libraryArtists,
    LibraryTab.albums => l10n.libraryAlbums,
  };
}

class _NoResultsState extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(context.icons.search, size: 32, color: AppColors.textMuted),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.noSearchResults,
            style: AppTextStyles.title.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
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
