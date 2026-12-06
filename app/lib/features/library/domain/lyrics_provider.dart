import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'lyrics_provider.freezed.dart';

/// One line of time-synced lyrics.
@freezed
abstract class LyricLine with _$LyricLine {
  /// Creates a lyric line that starts at [start].
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory LyricLine({
    required Duration start,
    required String text,

    /// Translation of [text], filled by the translation source when enabled.
    String? translation,
  }) = _LyricLine;
}

/// Lyrics of a track, time-synced, plain, or both.
@freezed
abstract class Lyrics with _$Lyrics {
  /// Creates a lyrics document.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory Lyrics({
    /// Time-synced lines, sorted by their start; empty for plain lyrics.
    @Default(<LyricLine>[]) List<LyricLine> synced,

    /// Unsynced text; empty when [synced] already carries the lyrics.
    @Default('') String plain,

    /// Translation of [plain], filled by the translation source when enabled.
    String? plainTranslation,
  }) = _Lyrics;
}

/// Convenience flags derived from a [Lyrics] document.
extension LyricsState on Lyrics {
  /// Whether [Lyrics.synced] carries lines.
  bool get hasSynced => synced.isNotEmpty;

  /// Whether [Lyrics.plain] carries text.
  bool get hasPlain => plain.trim().isNotEmpty;

  /// Whether there is nothing to show.
  bool get isEmpty => !hasSynced && !hasPlain;
}

/// Supplies the lyrics of a track.
///
/// Implementations follow the search order: stored metadata first, online
/// sources only when the stored lyrics have no timing.
abstract interface class LyricsProvider {
  /// Lyrics of [track], or `null` when there are none.
  ///
  /// [searchOnline] is false when the listener asked to keep the search local.
  Future<Result<Lyrics?>> lyricsFor(Track track, {bool searchOnline = true});
}

/// Online source of lyrics, tried in order as fallbacks.
abstract interface class LyricsSource {
  /// Lyrics of [track] from this source, or `null` when it has none.
  Future<Result<Lyrics?>> fetch(Track track);
}
