/// Lyrics stored for one track, with the translations cached for them.
///
/// [text] is the raw value Alloy keeps in the track row (LRC when it has
/// timestamps, plain text otherwise). [StoredLyricsTranslation.lyricsHash] is
/// the hash of the source lines the translation was made from, so an import
/// only restores translations that still match the lyrics on this device.
final class StoredLyrics {
  /// Creates a stored lyrics entry.
  const new({
    required this.trackId,
    required this.text,
    this.translations = const <StoredLyricsTranslation>[],
  });

  /// Track the lyrics belong to.
  final String trackId;

  /// Raw lyrics text.
  final String text;

  /// Cached translations of [text].
  final List<StoredLyricsTranslation> translations;
}

/// One cached translation of stored lyrics.
final class StoredLyricsTranslation {
  /// Creates a cached translation.
  const new({
    required this.language,
    required this.lyricsHash,
    required this.lines,
  });

  /// Target language code, such as `es`.
  final String language;

  /// Hash of the source lines the translation was made from.
  final String lyricsHash;

  /// One entry per source line; null where it could not be translated.
  final List<String?> lines;
}

/// What one lyrics restore brought over.
final class LyricsRestoreReport {
  /// Creates a restore report.
  const new({this.lyrics = 0, this.translations = 0});

  /// Tracks whose stored lyrics were written.
  final int lyrics;

  /// Cached translations that were written.
  final int translations;
}
