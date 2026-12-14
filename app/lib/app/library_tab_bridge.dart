import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Applies the stored library section at startup and when the preference
/// changes.
///
/// The setting lives in the settings feature while the visible section lives
/// in the library feature; this provider is the one place that maps one to
/// the other, so neither feature imports the other's presentation layer.
final libraryTabBridgeProvider = Provider<void>((ref) {
  ref.listen(settingsProvider.select((settings) => settings.libraryStartTab), (
    _,
    next,
  ) {
    ref.read(libraryTabProvider.notifier).select(_sectionOf(next));
  }, fireImmediately: true);
});

/// Library section that corresponds to [tab].
LibraryTab _sectionOf(LibraryStartTab tab) {
  return switch (tab) {
    LibraryStartTab.tracks => LibraryTab.tracks,
    LibraryStartTab.playlists => LibraryTab.playlists,
    LibraryStartTab.artists => LibraryTab.artists,
    LibraryStartTab.albums => LibraryTab.albums,
  };
}
