import 'package:alloy/features/library/domain/album_sort.dart';
import 'package:alloy/features/library/domain/album_view.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/artist_sort.dart';
import 'package:alloy/features/library/domain/artist_view.dart';
import 'package:alloy/features/library/domain/library_tab_size.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/domain/track_sort.dart';
import 'package:alloy/features/playlists/domain/playlist_sort.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'library_view_options.g.dart';

/// Order, layout and shared tab options of the library.
@immutable
class LibraryViewOptions {
  /// Creates options; the defaults match the layout the library opens with.
  const new({
    this.tracksSort = TrackSort.titleAscending,
    this.showDuration = false,
    this.playlistsSort = PlaylistSort.titleAscending,
    this.artistsSort = ArtistSort.titleAscending,
    this.albumsSort = AlbumSort.titleAscending,
    this.albumsView = AlbumView.circles,
    this.albumsColumns = AlbumColumns.three,
    this.artistsView = ArtistView.grid,
    this.artistsGroupBy = ArtistGroupBy.songArtist,
    this.hideUnknownArtists = false,
    this.splitCollaborations = false,
    this.tabOrder = const [
      LibraryStartTab.tracks,
      LibraryStartTab.playlists,
      LibraryStartTab.artists,
      LibraryStartTab.albums,
    ],
    this.hiddenTabs = const [],
    this.tabSize = LibraryTabSize.large,
  });

  /// Order of the tracks section.
  final TrackSort tracksSort;

  /// Whether every track row shows the track length.
  final bool showDuration;

  /// Order of the playlists section.
  final PlaylistSort playlistsSort;

  /// Order of the artists section.
  final ArtistSort artistsSort;

  /// Order of the albums section.
  final AlbumSort albumsSort;

  /// Layout of the albums section.
  final AlbumView albumsView;

  /// Covers per row of the albums grid.
  final AlbumColumns albumsColumns;

  /// Layout of the artists section.
  final ArtistView artistsView;

  /// Credited tag the artists section groups tracks by.
  final ArtistGroupBy artistsGroupBy;

  /// Whether the artists section hides its `<unknown>` row.
  final bool hideUnknownArtists;

  /// Whether a collaboration credit is split into each credited artist.
  final bool splitCollaborations;

  /// Display order of the library tabs; every tab is listed.
  final List<LibraryStartTab> tabOrder;

  /// Library tabs the bar hides.
  final List<LibraryStartTab> hiddenTabs;

  /// Size of the library tab labels.
  final LibraryTabSize tabSize;

  /// Returns a copy with the given fields replaced.
  LibraryViewOptions copyWith({
    TrackSort? tracksSort,
    bool? showDuration,
    PlaylistSort? playlistsSort,
    ArtistSort? artistsSort,
    AlbumSort? albumsSort,
    AlbumView? albumsView,
    AlbumColumns? albumsColumns,
    ArtistView? artistsView,
    ArtistGroupBy? artistsGroupBy,
    bool? hideUnknownArtists,
    bool? splitCollaborations,
    List<LibraryStartTab>? tabOrder,
    List<LibraryStartTab>? hiddenTabs,
    LibraryTabSize? tabSize,
  }) {
    return LibraryViewOptions(
      tracksSort: tracksSort ?? this.tracksSort,
      showDuration: showDuration ?? this.showDuration,
      playlistsSort: playlistsSort ?? this.playlistsSort,
      artistsSort: artistsSort ?? this.artistsSort,
      albumsSort: albumsSort ?? this.albumsSort,
      albumsView: albumsView ?? this.albumsView,
      albumsColumns: albumsColumns ?? this.albumsColumns,
      artistsView: artistsView ?? this.artistsView,
      artistsGroupBy: artistsGroupBy ?? this.artistsGroupBy,
      hideUnknownArtists: hideUnknownArtists ?? this.hideUnknownArtists,
      splitCollaborations: splitCollaborations ?? this.splitCollaborations,
      tabOrder: tabOrder ?? this.tabOrder,
      hiddenTabs: hiddenTabs ?? this.hiddenTabs,
      tabSize: tabSize ?? this.tabSize,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is LibraryViewOptions &&
            other.tracksSort == tracksSort &&
            other.showDuration == showDuration &&
            other.playlistsSort == playlistsSort &&
            other.artistsSort == artistsSort &&
            other.albumsSort == albumsSort &&
            other.albumsView == albumsView &&
            other.albumsColumns == albumsColumns &&
            other.artistsView == artistsView &&
            other.artistsGroupBy == artistsGroupBy &&
            other.hideUnknownArtists == hideUnknownArtists &&
            other.splitCollaborations == splitCollaborations &&
            listEquals(other.tabOrder, tabOrder) &&
            listEquals(other.hiddenTabs, hiddenTabs) &&
            other.tabSize == tabSize;
  }

  @override
  int get hashCode => Object.hash(
    tracksSort,
    showDuration,
    playlistsSort,
    artistsSort,
    albumsSort,
    albumsView,
    albumsColumns,
    artistsView,
    artistsGroupBy,
    hideUnknownArtists,
    splitCollaborations,
    Object.hashAll(tabOrder),
    Object.hashAll(hiddenTabs),
    tabSize,
  );
}

/// Library tabs shown in the bar, in order; tracks when everything is hidden.
List<LibraryStartTab> visibleLibraryTabs(LibraryViewOptions options) {
  final visible = [
    for (final tab in options.tabOrder)
      if (!options.hiddenTabs.contains(tab)) tab,
  ];
  return visible.isEmpty ? const [LibraryStartTab.tracks] : visible;
}

/// Artists of [tracks] as the artists section groups them under [options].
List<Artist> libraryArtists(List<Track> tracks, LibraryViewOptions options) {
  return artistsFromTracks(
    tracks,
    groupBy: options.artistsGroupBy,
    includeUnknown: !options.hideUnknownArtists,
    splitCollaborations: options.splitCollaborations,
  );
}

/// Tracks of [tracks] credited to [artist] under [options].
List<Track> libraryArtistTracks(
  List<Track> tracks,
  Artist artist,
  LibraryViewOptions options,
) {
  return artistTracks(
    tracks,
    artist,
    groupBy: options.artistsGroupBy,
    splitCollaborations: options.splitCollaborations,
  );
}

/// Artist row of [track] in [tracks] under [options], when the section shows
/// it.
Artist? libraryArtistOfTrack(
  List<Track> tracks,
  Track track,
  LibraryViewOptions options,
) {
  final credits = trackArtistCredits(
    track,
    groupBy: options.artistsGroupBy,
    splitCollaborations: options.splitCollaborations,
  );
  final ids = credits.isEmpty
      ? const {unknownArtistId}
      : {for (final name in credits) artistKey(name)};
  for (final artist in libraryArtists(tracks, options)) {
    if (ids.contains(artist.id)) return artist;
  }
  return null;
}

/// Holds the chosen options of the library while the app is running.
@Riverpod(keepAlive: true)
class LibraryViewOptionsNotifier extends _$LibraryViewOptionsNotifier {
  @override
  LibraryViewOptions build() => const LibraryViewOptions();

  /// Replaces every library option at once, used when stored settings load or
  /// change.
  void replace(LibraryViewOptions value) {
    if (state == value) return;
    state = value;
  }

  /// Reorders the tracks section.
  void setTracksSort(TrackSort sort) =>
      state = state.copyWith(tracksSort: sort);

  /// Shows or hides the track length in every tracks row.
  void setShowDuration(bool show) => state = state.copyWith(showDuration: show);

  /// Reorders the playlists section.
  void setPlaylistsSort(PlaylistSort sort) =>
      state = state.copyWith(playlistsSort: sort);

  /// Reorders the artists section.
  void setArtistsSort(ArtistSort sort) =>
      state = state.copyWith(artistsSort: sort);

  /// Reorders the albums section.
  void setAlbumsSort(AlbumSort sort) =>
      state = state.copyWith(albumsSort: sort);

  /// Selects the layout of the albums section.
  void setAlbumsView(AlbumView view) =>
      state = state.copyWith(albumsView: view);

  /// Selects the covers per row of the albums grid.
  void setAlbumsColumns(AlbumColumns columns) =>
      state = state.copyWith(albumsColumns: columns);

  /// Selects the layout of the artists section.
  void setArtistsView(ArtistView view) =>
      state = state.copyWith(artistsView: view);

  /// Selects the tag the artists section groups tracks by.
  void setArtistsGroupBy(ArtistGroupBy groupBy) =>
      state = state.copyWith(artistsGroupBy: groupBy);

  /// Whether the artists section hides its `<unknown>` row.
  void setHideUnknownArtists(bool hide) =>
      state = state.copyWith(hideUnknownArtists: hide);

  /// Whether a collaboration credit is split into its artists.
  void setSplitCollaborations(bool split) =>
      state = state.copyWith(splitCollaborations: split);

  /// Selects the size of the library tab labels.
  void setTabSize(LibraryTabSize size) => state = state.copyWith(tabSize: size);

  /// Stores the display order of the library tabs.
  void setTabOrder(List<LibraryStartTab> order) =>
      state = state.copyWith(tabOrder: order);

  /// Shows or hides [tab] in the bar; the last visible tab stays visible.
  void setTabHidden(LibraryStartTab tab, bool hidden) {
    final next = {...state.hiddenTabs};
    if (hidden) {
      next.add(tab);
    } else {
      next.remove(tab);
    }
    final visible = state.tabOrder.where((tab) => !next.contains(tab)).length;
    if (visible == 0) return;
    state = state.copyWith(
      hiddenTabs: [
        for (final candidate in LibraryStartTab.values)
          if (next.contains(candidate)) candidate,
      ],
    );
  }

  /// Moves [tab] one place up (-1) or down (1) in the tab order.
  void moveTab(LibraryStartTab tab, int offset) {
    final from = state.tabOrder.indexOf(tab);
    final to = from + offset;
    if (from < 0 || to < 0 || to >= state.tabOrder.length) return;
    final order = [...state.tabOrder]
      ..removeAt(from)
      ..insert(to, tab);
    state = state.copyWith(tabOrder: order);
  }
}
