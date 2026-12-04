import 'package:alloy/core/failure.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'duplicates_notifier.g.dart';

/// Copies selected for deletion on the duplicates screen.
///
/// Auto-disposes with the screen, so leaving the page clears the selection.
/// The kept copy of each group is never selected by the UI.
@riverpod
class DuplicatesNotifier extends _$DuplicatesNotifier {
  @override
  Set<String> build() => const {};

  /// Adds or removes [trackId] from the selection.
  void toggle(String trackId) {
    state = state.contains(trackId)
        ? ({...state}..remove(trackId))
        : {...state, trackId};
  }

  /// Deletes [tracks] from disk and from the library.
  ///
  /// Every file is attempted even after one fails, so a single locked file
  /// does not block the rest. Returns the first failure, or null on success.
  Future<Failure?> delete(Iterable<Track> tracks) async {
    final repository = ref.read(libraryRepositoryProvider);
    Failure? failure;
    final deleted = <String>{};
    for (final track in tracks) {
      final result = await repository.deleteTrack(track);
      final error = result.failureOrNull;
      if (error == null) {
        deleted.add(track.id);
      } else {
        failure ??= error;
      }
    }
    state = state.difference(deleted);
    return failure;
  }
}
