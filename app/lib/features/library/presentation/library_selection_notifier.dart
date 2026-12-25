import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/library_view_options.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'library_selection_notifier.g.dart';

/// Selection and pin state of one library section.
final class LibrarySectionState {
  /// Creates the state of a section; empty by default.
  const new({this.selected = const {}, this.pinned = const {}});

  /// Ids marked in the selection mode of the section.
  final Set<String> selected;

  /// Ids pinned on top of the section.
  final Set<String> pinned;
}

/// What the listener selected and pinned in each library section.
///
/// Lives per section so switching tabs keeps every selection and every pin.
/// Ids that no longer exist in the library are dropped on the next library
/// change.
@Riverpod(keepAlive: true)
class LibrarySelectionNotifier extends _$LibrarySelectionNotifier {
  final _selected = <LibraryTab, Set<String>>{};
  final _pinned = <LibraryTab, Set<String>>{};

  @override
  Map<LibraryTab, LibrarySectionState> build() {
    final tracks = ref.watch(libraryProvider).value ?? const <Track>[];
    final options = ref.watch(libraryViewOptionsProvider);
    _prune({
      LibraryTab.tracks: {for (final track in tracks) track.id},
      LibraryTab.artists: {
        for (final artist in libraryArtists(tracks, options)) artist.id,
      },
      LibraryTab.albums: {
        for (final album in albumsFromTracks(tracks)) album.id,
      },
    });
    return _snapshot();
  }

  /// Marks or unmarks [id] in the selection mode of [tab].
  void toggleSelection(LibraryTab tab, String id) {
    final selected = _selected[tab] ??= {};
    if (!selected.remove(id)) selected.add(id);
    _publish();
  }

  /// Pins or unpins [id] on top of [tab].
  void togglePin(LibraryTab tab, String id) {
    final pinned = _pinned[tab] ??= {};
    if (!pinned.remove(id)) pinned.add(id);
    _publish();
  }

  /// Pins or unpins every id of [ids] on top of [tab].
  void setPinned(LibraryTab tab, Iterable<String> ids, bool pinned) {
    final marks = _pinned[tab] ??= {};
    if (pinned) {
      marks.addAll(ids);
    } else {
      marks.removeAll(ids);
    }
    _publish();
  }

  /// Marks every id of [ids] in the selection mode of [tab].
  void selectAll(LibraryTab tab, Iterable<String> ids) {
    (_selected[tab] ??= {}).addAll(ids);
    _publish();
  }

  /// Leaves the selection mode of [tab], dropping its marks.
  void clearSelection(LibraryTab tab) {
    if (_selected.remove(tab) == null) return;
    _publish();
  }

  /// Whether [id] is selected in [tab].
  bool isSelected(LibraryTab tab, String id) =>
      _selected[tab]?.contains(id) ?? false;

  /// Whether [id] is pinned in [tab].
  bool isPinned(LibraryTab tab, String id) =>
      _pinned[tab]?.contains(id) ?? false;

  void _publish() => state = _snapshot();

  Map<LibraryTab, LibrarySectionState> _snapshot() {
    final tabs = {..._selected.keys, ..._pinned.keys};
    return {
      for (final tab in tabs)
        tab: LibrarySectionState(
          selected: Set.unmodifiable(_selected[tab] ?? const <String>{}),
          pinned: Set.unmodifiable(_pinned[tab] ?? const <String>{}),
        ),
    };
  }

  void _prune(Map<LibraryTab, Set<String>> valid) {
    for (final entry in valid.entries) {
      _selected[entry.key]?.retainAll(entry.value);
      _pinned[entry.key]?.retainAll(entry.value);
    }
  }
}
