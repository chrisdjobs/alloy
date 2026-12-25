import 'dart:async';

import 'package:alloy/features/library/presentation/library_view_options.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keeps the per-tab library options in step with the stored settings.
///
/// Settings are the source of truth: they seed the options at startup,
/// changes made on a library sheet are written back, and settings changed
/// elsewhere (such as importing a profile) are applied to the options. Each
/// side compares before writing, so they never echo each other.
final libraryViewOptionsBridgeProvider = Provider<void>((ref) {
  final settingsNotifier = ref.read(settingsProvider.notifier);
  var stored = ref.read(settingsProvider);

  void applyToOptions(AppSettings settings) {
    ref
        .read(libraryViewOptionsProvider.notifier)
        .replace(
          LibraryViewOptions(
            tracksSort: settings.libraryTracksSort,
            showDuration: settings.libraryShowDuration,
            playlistsSort: settings.libraryPlaylistsSort,
            artistsSort: settings.libraryArtistsSort,
            albumsSort: settings.libraryAlbumsSort,
            albumsView: settings.libraryAlbumsView,
            albumsColumns: settings.libraryAlbumsColumns,
            artistsView: settings.libraryArtistsView,
            artistsGroupBy: settings.libraryArtistsGroupBy,
            hideUnknownArtists: settings.libraryHideUnknownArtists,
            splitCollaborations: settings.librarySplitCollaborations,
            tabOrder: settings.libraryTabOrder,
            hiddenTabs: settings.hiddenLibraryTabs,
            tabSize: settings.libraryTabSize,
          ),
        );
  }

  applyToOptions(stored);

  ref
    ..listen(settingsProvider, (previous, next) {
      stored = next;
      applyToOptions(next);
    })
    ..listen(libraryViewOptionsProvider, (previous, next) {
      final updated = stored.copyWith(
        libraryTracksSort: next.tracksSort,
        libraryShowDuration: next.showDuration,
        libraryPlaylistsSort: next.playlistsSort,
        libraryArtistsSort: next.artistsSort,
        libraryAlbumsSort: next.albumsSort,
        libraryAlbumsView: next.albumsView,
        libraryAlbumsColumns: next.albumsColumns,
        libraryArtistsView: next.artistsView,
        libraryArtistsGroupBy: next.artistsGroupBy,
        libraryHideUnknownArtists: next.hideUnknownArtists,
        librarySplitCollaborations: next.splitCollaborations,
        libraryTabOrder: next.tabOrder,
        hiddenLibraryTabs: next.hiddenTabs,
        libraryTabSize: next.tabSize,
      );
      if (updated == stored) return;
      stored = updated;
      unawaited(settingsNotifier.replace(updated));
    });
});
