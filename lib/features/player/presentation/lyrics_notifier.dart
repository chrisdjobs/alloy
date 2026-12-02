import 'dart:async';

import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/library/domain/lyrics_provider_ref.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lyrics_notifier.g.dart';

/// Lyrics options shared by the player view and its overflow menu.
///
/// Kept separate from the per-track session so opening the menu does not start
/// a lyrics search.
@Riverpod(keepAlive: true)
class LyricsPreferences extends _$LyricsPreferences {
  @override
  LyricsPreferencesState build() => const LyricsPreferencesState();

  /// Whether online sources are searched when a track has no stored lyrics.
  void setSearchSynced(bool value) {
    state = state.copyWith(searchSynced: value);
  }

  /// Whether the translation under each line is shown.
  ///
  /// The translation source is not implemented yet; the flag is ready for it.
  void setTranslate(bool value) {
    state = state.copyWith(translate: value);
  }
}

/// Values of [LyricsPreferences].
final class LyricsPreferencesState {
  /// Creates the preferences.
  const new({this.searchSynced = true, this.translate = false});

  /// Whether online synced lyrics are searched by default.
  final bool searchSynced;

  /// Whether the translation of each line is shown.
  final bool translate;

  /// Returns a copy with the given values replaced.
  LyricsPreferencesState copyWith({bool? searchSynced, bool? translate}) {
    return LyricsPreferencesState(
      searchSynced: searchSynced ?? this.searchSynced,
      translate: translate ?? this.translate,
    );
  }
}

/// Lyrics of one track, plus the line that playback is currently on.
@riverpod
class LyricsSession extends _$LyricsSession {
  late final Track _track;
  var _alive = true;

  @override
  LyricsSessionState build(Track track) {
    _track = track;
    ref.onDispose(() => _alive = false);

    ref.listen(lyricsPreferencesProvider, (previous, next) {
      if (previous != null && previous.searchSynced != next.searchSynced) {
        unawaited(load());
      }
    });
    ref.listen(
      playerProvider,
      (_, player) => _syncLine(player.value?.position ?? Duration.zero),
    );

    // Build must stay synchronous; the fetch runs once the state exists.
    unawaited(Future.microtask(load));
    return const LyricsSessionState(loading: true);
  }

  /// Fetches the lyrics, searching online only when the listener allows it.
  Future<void> load() async {
    state = state.copyWith(loading: true, clearError: true);
    final result = await ref
        .read(lyricsProvider)
        .lyricsFor(
          _track,
          searchOnline: ref.read(lyricsPreferencesProvider).searchSynced,
        );
    if (!_alive) return;

    final failure = result.failureOrNull;
    if (failure != null) {
      state = state.copyWith(
        loading: false,
        error: failure.message ?? 'Could not load the lyrics',
      );
      return;
    }

    final lyrics = result.valueOrNull;
    state = LyricsSessionState(
      lyrics: lyrics,
      currentLine: lyrics != null && lyrics.hasSynced ? state.currentLine : -1,
    );
    _syncLine(ref.read(playerProvider).value?.position ?? Duration.zero);
  }

  /// Marks the line that contains [position].
  void _syncLine(Duration position) {
    final lines = state.lyrics?.synced;
    if (lines == null || lines.isEmpty) return;

    var index = -1;
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].start > position) break;
      index = i;
    }
    if (index != state.currentLine) {
      state = state.copyWith(currentLine: index);
    }
  }
}

/// State of [LyricsSession].
final class LyricsSessionState {
  /// Creates the state.
  const new({
    this.lyrics,
    this.loading = false,
    this.error,
    this.currentLine = -1,
  });

  /// Lyrics of the track, or `null` when it has none.
  final Lyrics? lyrics;

  /// Whether a search is in flight.
  final bool loading;

  /// Why the search failed, when it did.
  final String? error;

  /// Index of the line playback is on; -1 before the first line.
  final int currentLine;

  /// Returns a copy with the given values replaced.
  LyricsSessionState copyWith({
    Lyrics? lyrics,
    bool? loading,
    String? error,
    bool clearError = false,
    int? currentLine,
  }) {
    return LyricsSessionState(
      lyrics: lyrics ?? this.lyrics,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      currentLine: currentLine ?? this.currentLine,
    );
  }
}
