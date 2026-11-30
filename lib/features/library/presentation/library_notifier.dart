import 'dart:async';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/library_repository.dart';
import 'package:alloy/features/library/domain/music_source.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/playlists/domain/playlist.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'library_notifier.freezed.dart';
part 'library_notifier.g.dart';

/// Sections of the library screen.
enum LibraryTab {
  /// Every track.
  tracks,

  /// Playlists: favorites and the lists created by the listener.
  playlists,

  /// Artists; designed but not built yet.
  artists,

  /// Albums; designed but not built yet.
  albums,
}

/// Repository behind the library; bootstrap overrides it with the local one.
final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  throw UnimplementedError(
    'libraryRepositoryProvider must be overridden during bootstrap',
  );
});

/// Exposes the stored tracks and scan actions to the UI.
@Riverpod(keepAlive: true)
class LibraryNotifier extends _$LibraryNotifier {
  @override
  Future<List<Track>> build() async {
    final repository = ref.watch(libraryRepositoryProvider);
    var ready = false;
    var disposed = false;

    final subscription = repository.tracksStream().listen(
      (tracks) {
        if (ready && !disposed) state = AsyncData(tracks);
      },
      onError: (Object error, StackTrace stackTrace) {
        if (ready && !disposed) state = AsyncError(error, stackTrace);
      },
    );

    ref.onDispose(() {
      disposed = true;
      unawaited(subscription.cancel());
    });

    final initial = await repository.tracksStream().first;
    ready = true;
    return initial;
  }

  /// Opens the folder picker and scans the chosen folder.
  Future<void> scanFolder() => _scan((repository) => repository.scanFolder());

  /// Rescans the last folder, picking one when none was chosen yet.
  Future<void> triggerScan() => _scan((repository) => repository.triggerScan());

  Future<void> _scan(
    Future<Result<void>> Function(LibraryRepository repository) action,
  ) async {
    final failure = (await action(ref.read(libraryRepositoryProvider)))
        .failureOrNull;
    if (failure == null) return;
    Logger.error(
      failure.message ?? 'Library scan failed',
      error: failure.cause,
      stackTrace: failure.stackTrace,
    );
    state = AsyncError(failure, failure.stackTrace ?? StackTrace.current);
  }
}

/// Progress of the running scan; the last event carries `isComplete: true`.
@Riverpod(keepAlive: true)
Stream<ScanProgress> scanProgress(Ref ref) {
  return ref.watch(libraryRepositoryProvider).scanProgress;
}

/// Section shown by the library screen.
@Riverpod(keepAlive: true)
class LibraryTabNotifier extends _$LibraryTabNotifier {
  @override
  LibraryTab build() => LibraryTab.tracks;

  /// Switches the visible section.
  void select(LibraryTab value) {
    if (state == value) return;
    state = value;
  }
}

/// Detail open over the library tabs; null while the tabs are visible.
@freezed
sealed class LibraryOpenDetail with _$LibraryOpenDetail {
  /// Detail of an artist.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory LibraryOpenDetail.artist(Artist artist) = LibraryArtistDetail;

  /// Detail of an album.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory LibraryOpenDetail.album(Album album) = LibraryAlbumDetail;

  /// Detail of a playlist.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory LibraryOpenDetail.playlist(Playlist playlist) =
      LibraryPlaylistDetail;
}

/// Detail shown over the library tabs.
///
/// Lives outside the screen state so other surfaces, such as the shell, can
/// close it and reveal the section tabs again.
@Riverpod(keepAlive: true)
class LibraryOpenDetailNotifier extends _$LibraryOpenDetailNotifier {
  @override
  LibraryOpenDetail? build() => null;

  /// Shows the detail of [artist].
  void openArtist(Artist artist) => state = LibraryOpenDetail.artist(artist);

  /// Shows the detail of [album].
  void openAlbum(Album album) => state = LibraryOpenDetail.album(album);

  /// Shows the detail of [playlist].
  void openPlaylist(Playlist playlist) =>
      state = LibraryOpenDetail.playlist(playlist);

  /// Closes the detail and returns to the tabs.
  void clear() => state = null;
}

/// Whether the library header shows the search field.
@Riverpod(keepAlive: true)
class LibrarySearchActiveNotifier extends _$LibrarySearchActiveNotifier {
  @override
  bool build() => false;

  /// Shows or hides the search field.
  void setActive(bool value) {
    if (state == value) return;
    state = value;
  }
}

/// Text typed in the library search field.
@Riverpod(keepAlive: true)
class LibrarySearchQueryNotifier extends _$LibrarySearchQueryNotifier {
  @override
  String build() => '';

  /// Replaces the query; an empty string shows the whole library.
  void updateQuery(String value) {
    if (state == value) return;
    state = value;
  }
}
