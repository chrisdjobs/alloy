import 'package:alloy/core/failure.dart';
import 'package:alloy/features/library/domain/duplicate_tracks.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'duplicates_notifier.g.dart';

/// Copies marked for deletion on the duplicates screen.
///
/// The first copy of every group is marked by default. The user can mark or
/// unmark any copy; the group-level action clears the group or restores its
/// default. Auto-disposes with the screen, so leaving the page clears it.
@riverpod
class DuplicatesNotifier extends _$DuplicatesNotifier {
  /// Copies the user marked on top of the defaults.
  final _included = <String>{};

  /// Copies the user unmarked from the defaults.
  final _excluded = <String>{};

  /// First copy of every group, the default selection.
  Set<String> _defaults = const {};

  @override
  Set<String> build() {
    final library = ref.watch(libraryProvider).value ?? const <Track>[];
    _defaults = {
      for (final group in duplicateGroups(library)) group.tracks.first.id,
    };
    return {..._defaults, ..._included}..removeAll(_excluded);
  }

  /// Marks or unmarks [trackId] for deletion.
  void toggle(String trackId) {
    if (state.contains(trackId)) {
      _included.remove(trackId);
      _excluded.add(trackId);
    } else {
      _excluded.remove(trackId);
      _included.add(trackId);
    }
    _refresh();
  }

  /// Unmarks every copy of [tracks], so the whole group is kept.
  void keepGroup(Iterable<Track> tracks) {
    for (final track in tracks) {
      _included.remove(track.id);
      _excluded.add(track.id);
    }
    _refresh();
  }

  /// Marks the first copy of [tracks] again, restoring the group default.
  void includeFirst(Iterable<Track> tracks) {
    if (tracks.isEmpty) return;
    final first = tracks.first;
    _excluded.remove(first.id);
    _included.remove(first.id);
    _refresh();
  }

  /// Deletes [tracks] from disk and from the library.
  ///
  /// A copy that survives in the same group receives the lists, favorites and
  /// play history of the deleted ones. Every file is attempted even after one
  /// fails, so a single locked file does not block the rest. Returns the first
  /// failure, or null on success.
  Future<Failure?> delete(Iterable<Track> tracks) async {
    final repository = ref.read(libraryRepositoryProvider);
    final deleting = {for (final track in tracks) track.id};
    final keepByTrack = <String, String?>{};
    final library = ref.read(libraryProvider).value ?? const <Track>[];
    for (final group in duplicateGroups(library)) {
      String? keepId;
      for (final track in group.tracks) {
        if (!deleting.contains(track.id)) {
          keepId = track.id;
          break;
        }
      }
      for (final track in group.tracks) {
        if (deleting.contains(track.id)) keepByTrack[track.id] = keepId;
      }
    }

    Failure? failure;
    final deleted = <String>{};
    for (final track in tracks) {
      final result = await repository.deleteTrack(
        track,
        keepId: keepByTrack[track.id],
      );
      final error = result.failureOrNull;
      if (error == null) {
        deleted.add(track.id);
      } else {
        failure ??= error;
      }
    }
    _included.removeAll(deleted);
    _excluded.removeAll(deleted);
    state = state.difference(deleted);
    return failure;
  }

  void _refresh() {
    state = {..._defaults, ..._included}..removeAll(_excluded);
  }
}
