import 'package:alloy/features/library/domain/lyrics_provider.dart';

/// Timestamp of an LRC line: `[mm:ss.xx]`, `[mm:ss.xxx]` or `[mm:ss]`.
final _timestamp = RegExp(r'\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]');

/// Metadata tag such as `[ar:Artist]`, never a lyric line.
final _metadata = RegExp(r'^\[[a-zA-Z]+:.*\]$');

/// Offset tag that shifts every timestamp by [Duration].
final _offset = RegExp(r'^\[offset:([+-]?\d+)\]$');

/// Parses [raw] as LRC when it carries timestamps, as plain text otherwise.
///
/// Stored lyrics may be either kind, so the format is detected instead of
/// trusting a flag. The result never contains metadata tags or blank lines.
Lyrics parseLyrics(String raw) {
  final synced = <LyricLine>[];
  final plain = <String>[];
  var offset = Duration.zero;

  for (final rawLine in raw.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;

    final offsetMatch = _offset.firstMatch(line);
    if (offsetMatch != null) {
      offset = Duration(milliseconds: int.parse(offsetMatch.group(1)!));
      continue;
    }
    if (_metadata.hasMatch(line)) continue;

    final stamps = _timestamp.allMatches(line).toList();
    if (stamps.isEmpty) {
      plain.add(line);
      continue;
    }

    final text = line.substring(stamps.last.end).trim();
    if (text.isEmpty) continue;
    for (final stamp in stamps) {
      synced.add(LyricLine(start: _startOf(stamp) + offset, text: text));
    }
  }

  if (synced.isNotEmpty) {
    synced.sort((a, b) => a.start.compareTo(b.start));
    return Lyrics(synced: synced);
  }
  return Lyrics(plain: plain.join('\n'));
}

/// Start of the timestamp captured by [match].
Duration _startOf(RegExpMatch match) {
  final minutes = int.parse(match.group(1)!);
  final seconds = int.parse(match.group(2)!);
  final fraction = match.group(3);
  // Hundredths are the common case; one digit is tenths and three are millis.
  final milliseconds = switch (fraction?.length) {
    null => 0,
    1 => int.parse(fraction!) * 100,
    2 => int.parse(fraction!) * 10,
    _ => int.parse(fraction!.padRight(3, '0').substring(0, 3)),
  };
  return Duration(
    minutes: minutes,
    seconds: seconds,
    milliseconds: milliseconds,
  );
}

/// Serializes [lyrics] back to storage, as LRC when it has timestamps.
///
/// Fetched lyrics are written to the same `tracks.lyrics` column the scan
/// fills, so [parseLyrics] reads them back without a second format.
String encodeLyrics(Lyrics lyrics) {
  if (!lyrics.hasSynced) return lyrics.plain;
  final buffer = StringBuffer();
  for (final line in lyrics.synced) {
    final minutes = line.start.inMinutes.toString().padLeft(2, '0');
    final seconds = (line.start.inSeconds % 60).toString().padLeft(2, '0');
    final hundredths = ((line.start.inMilliseconds % 1000) ~/ 10)
        .toString()
        .padLeft(2, '0');
    buffer.writeln('[$minutes:$seconds.$hundredths] ${line.text}');
  }
  return buffer.toString().trimRight();
}
