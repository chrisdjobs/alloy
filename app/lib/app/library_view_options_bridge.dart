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
    final current = ref.read(libraryViewOptionsProvider);
    if (current.tracksSort == settings.libraryTracksSort &&
        current.showDuration == settings.libraryShowDuration &&
        current.playlistsSort == settings.libraryPlaylistsSort &&
        current.artistsSort == settings.libraryArtistsSort &&
        current.albumsSort == settings.libraryAlbumsSort) {
      return;
    }
    ref.read(libraryViewOptionsProvider.notifier).options = LibraryViewOptions(
      tracksSort: settings.libraryTracksSort,
      showDuration: settings.libraryShowDuration,
      playlistsSort: settings.libraryPlaylistsSort,
      artistsSort: settings.libraryArtistsSort,
      albumsSort: settings.libraryAlbumsSort,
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
      );
      if (updated == stored) return;
      stored = updated;
      unawaited(settingsNotifier.replace(updated));
    });
});
