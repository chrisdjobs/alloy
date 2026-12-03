import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/library/domain/lyrics_provider_ref.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/domain/translation_service_ref.dart';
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
  void setTranslate(bool value) {
    state = state.copyWith(translate: value);
  }

  /// Sets the translation target language; null follows the device.
  void setTranslationLanguage(String? code) {
    state = code == null
        ? state.copyWith(clearTranslationLanguage: true)
        : state.copyWith(translationLanguage: code);
  }
}

/// Values of [LyricsPreferences].
final class LyricsPreferencesState {
  /// Creates the preferences.
  const new({
    this.searchSynced = true,
    this.translate = false,
    this.translationLanguage,
  });

  /// Whether online synced lyrics are searched by default.
  final bool searchSynced;

  /// Whether the translation of each line is shown.
  final bool translate;

  /// Target language of the translation; null follows the device.
  final String? translationLanguage;

  /// Returns a copy with the given values replaced.
  LyricsPreferencesState copyWith({
    bool? searchSynced,
    bool? translate,
    String? translationLanguage,
    bool clearTranslationLanguage = false,
  }) {
    return LyricsPreferencesState(
      searchSynced: searchSynced ?? this.searchSynced,
      translate: translate ?? this.translate,
      translationLanguage: clearTranslationLanguage
          ? null
          : (translationLanguage ?? this.translationLanguage),
    );
  }
}

/// Lyrics of one track, plus the line that playback is currently on.
@riverpod
class LyricsSession extends _$LyricsSession {
  late final Track _track;
  var _alive = true;

  /// Generation of the running translation, so a result for lyrics that are no
  /// longer on screen is dropped instead of overwriting the new ones.
  var _translation = 0;

  /// Smallest gap between two user-triggered searches.
  ///
  /// A retry reaches the online sources, so fast taps must not become one
  /// request per tap: the first retry of a burst goes through, the rest wait.
  static const _retryDebounce = Duration(seconds: 2);

  /// When the last retry was accepted, or null before the first one.
  DateTime? _lastRetryAt;

  @override
  LyricsSessionState build(Track track) {
    _track = track;
    ref.onDispose(() => _alive = false);

    ref.listen(lyricsPreferencesProvider, (previous, next) {
      if (previous == null) return;
      // Another search means different lyrics; a translation change only needs
      // the lines already on screen to be translated again.
      if (previous.searchSynced != next.searchSynced) {
        unawaited(load());
        return;
      }
      if (previous.translate != next.translate ||
          previous.translationLanguage != next.translationLanguage) {
        unawaited(_translate());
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
  ///
  /// The translation is a second step: the lines are shown as soon as they
  /// arrive and the translation is attached when the service answers, so a
  /// slow or failed translation never hides the lyrics.
  Future<void> load() async {
    _translation++;
    state = state.copyWith(loading: true, translating: false, clearError: true);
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
    await _translate();
  }

  /// Searches again after a failed or empty search.
  ///
  /// Debounced and ignored while a search is in flight, so the retry button
  /// cannot turn a burst of taps into a burst of network requests.
  Future<void> retry() async {
    if (!_alive || state.loading) return;
    final now = DateTime.now();
    final last = _lastRetryAt;
    if (last != null && now.difference(last) < _retryDebounce) return;
    _lastRetryAt = now;
    await load();
  }

  /// Translates the loaded lines again after a failed attempt.
  Future<void> retryTranslation() => _translate();

  /// Translates the lines on screen when the option is on.
  ///
  /// The lyrics stay untouched, so turning the option off and on again never
  /// needs another search.
  Future<void> _translate() async {
    final preferences = ref.read(lyricsPreferencesProvider);
    final lyrics = state.lyrics;
    final generation = ++_translation;

    if (!preferences.translate || lyrics == null || lyrics.isEmpty) {
      if (state.translating) state = state.copyWith(translating: false);
      return;
    }

    state = state.copyWith(translating: true, clearError: true);
    final outcome = await _translated(lyrics, _targetLanguage(preferences));
    if (!_alive || generation != _translation) return;

    state = state.copyWith(
      lyrics: outcome.lyrics,
      translating: false,
      error: outcome.error,
      clearError: outcome.error == null,
    );
    _syncLine(ref.read(playerProvider).value?.position ?? Duration.zero);
  }

  /// Language the lines are translated into; the device one when unset.
  String _targetLanguage(LyricsPreferencesState preferences) {
    final code = preferences.translationLanguage?.trim();
    if (code != null && code.isNotEmpty) return code;
    return PlatformDispatcher.instance.locale.languageCode;
  }

  /// Returns [lyrics] with the translations attached, plus the error if any.
  Future<({Lyrics lyrics, String? error})> _translated(
    Lyrics lyrics,
    String targetLanguage,
  ) async {
    const failureMessage = 'Could not translate the lyrics';
    final service = ref.read(translationServiceProvider);

    if (lyrics.hasSynced) {
      final result = await service.translateLines(
        trackId: _track.id,
        lines: [for (final line in lyrics.synced) line.text],
        targetLanguage: targetLanguage,
      );
      final failure = result.failureOrNull;
      if (failure != null) {
        return (lyrics: lyrics, error: failure.message ?? failureMessage);
      }
      final translations = result.valueOrNull;
      if (translations == null) return (lyrics: lyrics, error: null);
      return (
        lyrics: lyrics.copyWith(
          // Built line by line so a line without a translation does not keep
          // the one from a previous language.
          synced: [
            for (var index = 0; index < lyrics.synced.length; index++)
              LyricLine(
                start: lyrics.synced[index].start,
                text: lyrics.synced[index].text,
                translation: _nonEmpty(
                  index < translations.length ? translations[index] : null,
                ),
              ),
          ],
        ),
        error: null,
      );
    }

    // Translate the plain text line by line so the translation keeps the
    // original line breaks.
    final lines = lyrics.plain.split('\n');
    final result = await service.translateLines(
      trackId: _track.id,
      lines: lines,
      targetLanguage: targetLanguage,
    );
    final failure = result.failureOrNull;
    if (failure != null) {
      return (lyrics: lyrics, error: failure.message ?? failureMessage);
    }
    final translations = result.valueOrNull;
    if (translations == null) return (lyrics: lyrics, error: null);
    final translated = [
      for (var index = 0; index < lines.length; index++)
        _nonEmpty(index < translations.length ? translations[index] : null) ??
            lines[index],
    ].join('\n');
    return (
      lyrics: Lyrics(
        synced: lyrics.synced,
        plain: lyrics.plain,
        plainTranslation: _nonEmpty(translated),
      ),
      error: null,
    );
  }

  /// A translation worth showing, or null for an empty one.
  String? _nonEmpty(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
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
    this.translating = false,
    this.error,
    this.currentLine = -1,
  });

  /// Lyrics of the track, or `null` when it has none.
  final Lyrics? lyrics;

  /// Whether a search is in flight.
  final bool loading;

  /// Whether a translation of the loaded lines is in flight.
  final bool translating;

  /// Why the search or the translation failed, when it did.
  final String? error;

  /// Index of the line playback is on; -1 before the first line.
  final int currentLine;

  /// Returns a copy with the given values replaced.
  LyricsSessionState copyWith({
    Lyrics? lyrics,
    bool? loading,
    bool? translating,
    String? error,
    bool clearError = false,
    int? currentLine,
  }) {
    return LyricsSessionState(
      lyrics: lyrics ?? this.lyrics,
      loading: loading ?? this.loading,
      translating: translating ?? this.translating,
      error: clearError ? null : (error ?? this.error),
      currentLine: currentLine ?? this.currentLine,
    );
  }
}
