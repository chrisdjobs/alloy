import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:path/path.dart' as p;

/// Parsed Internet Archive item: either a multi-track album or a single track.
sealed class ArchiveEntry {
  const new();
}

/// An item that holds several playable tracks.
final class ArchiveAlbumEntry extends ArchiveEntry {
  /// Creates an album entry.
  const new(this.album);

  /// The parsed album.
  final DownloadAlbum album;
}

/// An item that holds a single playable track.
final class ArchiveTrackEntry extends ArchiveEntry {
  /// Creates a track entry.
  const new(this.track);

  /// The parsed track.
  final DownloadTrack track;
}

/// Maps an Internet Archive file [format] and [name] to an accepted format.
///
/// The extension wins when it names a container the library can play; the
/// Internet Archive format label is the fallback. MP3 is accepted only when it
/// is 320 kbps: the Archive labels those files as `320Kbps MP3` or reports a
/// bitrate of 320, while the other MP3 files are derived VBR (around
/// 160–190 kbps) or lower. Returns null for non-audio files, unsupported
/// formats such as WAVE or AIFF, and MP3 below 320 kbps.
DownloadAudioFormat? archiveAudioFormat(
  String format,
  String name, {
  Object? bitrate,
  int? sizeBytes,
  int? durationMs,
}) {
  final extension = p.extension(name).replaceFirst('.', '').toLowerCase();
  if (extension == 'mp3') {
    return _is320Mp3(format, bitrate, sizeBytes, durationMs)
        ? DownloadAudioFormat.mp3_320
        : null;
  }
  final fromExtension = switch (extension) {
    'flac' => DownloadAudioFormat.flac,
    'm4a' => DownloadAudioFormat.m4a,
    'ogg' || 'oga' => DownloadAudioFormat.ogg,
    'opus' => DownloadAudioFormat.opus,
    _ => null,
  };
  if (fromExtension != null) return fromExtension;

  final label = format.trim().toLowerCase();
  if (label.isEmpty) return null;
  if (label.contains('flac')) return DownloadAudioFormat.flac;
  if (label.contains('mpeg-4 audio') ||
      label.contains('mpeg4 audio') ||
      label.contains('aac') ||
      label.contains('alac') ||
      label.contains('apple lossless')) {
    return DownloadAudioFormat.m4a;
  }
  if (label.contains('opus')) return DownloadAudioFormat.opus;
  if (label.contains('ogg') || label.contains('vorbis')) {
    return DownloadAudioFormat.ogg;
  }
  if (label.contains('mp3') || label.contains('mpeg audio')) {
    return _is320Mp3(format, bitrate, sizeBytes, durationMs)
        ? DownloadAudioFormat.mp3_320
        : null;
  }
  return null;
}

bool _is320Mp3(
  String format,
  Object? bitrate,
  int? sizeBytes,
  int? durationMs,
) {
  final label = format.trim().toLowerCase();
  final labelBitrate = _labelBitrate(label);
  if (labelBitrate != null) return labelBitrate >= 320;
  if (label.contains('320')) return true;
  final reported = _parseKbps(bitrate);
  if (reported != null) return reported >= 320;
  final estimated = _estimatedKbps(sizeBytes, durationMs);
  return estimated != null && estimated >= 300;
}

int? _labelBitrate(String label) {
  final match = RegExp(r'(\d{1,3})\s*kbps').firstMatch(label);
  if (match == null) return null;
  return int.tryParse(match.group(1)!);
}

int? _parseKbps(Object? value) {
  if (value is num) return value.round();
  if (value is! String) return null;
  final match = RegExp(r'\d+(?:\.\d+)?').firstMatch(value.trim());
  if (match == null) return null;
  return double.tryParse(match.group(0)!)?.round();
}

int? _estimatedKbps(int? sizeBytes, int? durationMs) {
  if (sizeBytes == null || durationMs == null) return null;
  if (sizeBytes <= 0 || durationMs <= 0) return null;
  return (sizeBytes * 8 / (durationMs / 1000) / 1000).round();
}

/// Reads an item from the `/metadata/{identifier}` payload.
///
/// Returns null when the item is unavailable, has no playable audio files or
/// is not an audio item. When an item holds several encodings of the same
/// track (a FLAC original plus a 320 kbps MP3, for example), the preferred
/// one is kept. MP3 files below 320 kbps are ignored.
ArchiveEntry? parseArchiveItem({
  required String identifier,
  required Map<String, dynamic> payload,
  required String baseUrl,
}) {
  if (payload['is_dark'] == true) return null;
  final metadata = payload['metadata'];
  final rawFiles = payload['files'];
  if (metadata is! Map || rawFiles is! List) return null;
  final meta = metadata.cast<String, dynamic>();

  final bestByBase = <String, Map<String, dynamic>>{};
  final formatsByBase = <String, DownloadAudioFormat>{};
  for (final raw in rawFiles) {
    if (raw is! Map) continue;
    final file = raw.cast<String, dynamic>();
    final name = '${file['name'] ?? ''}'.trim();
    if (name.isEmpty) continue;
    final durationMs = _durationMs(file['length']);
    final format = archiveAudioFormat(
      '${file['format'] ?? ''}',
      name,
      bitrate: file['bitrate'],
      sizeBytes: _intValue(file['size']),
      durationMs: durationMs,
    );
    if (format == null) continue;
    final base = _baseKey(name);
    if (base.isEmpty) continue;
    final current = bestByBase[base];
    if (current == null) {
      bestByBase[base] = file;
      formatsByBase[base] = format;
      continue;
    }
    final currentFormat = formatsByBase[base]!;
    if (_preferFile(
      candidate: file,
      candidateFormat: format,
      current: current,
      currentFormat: currentFormat,
    )) {
      bestByBase[base] = file;
      formatsByBase[base] = format;
    }
  }
  if (bestByBase.isEmpty) return null;

  final audioFiles = bestByBase.values.toList(growable: false);
  final isAlbum = audioFiles.length > 1;
  final itemTitle = _text(meta['title']) ?? identifier;
  final itemArtist = _text(meta['creator']);
  final itemYear =
      _year(meta['year']) ?? _year(meta['date']) ?? _year(meta['publicdate']);
  final itemGenre = _text(meta['genre']);
  final coverUrl = _coverUrl(
    identifier,
    rawFiles,
    bestByBase.keys.toSet(),
    baseUrl,
  );

  final fileAlbums = <String, int>{};
  for (final file in audioFiles) {
    final album = _text(file['album']);
    if (album != null) {
      fileAlbums.update(album, (count) => count + 1, ifAbsent: () => 1);
    }
  }
  final albumTitle = isAlbum
      ? (_mostCommon(fileAlbums) ?? _cleanTitle(itemTitle))
      : _mostCommon(fileAlbums);
  final albumArtist =
      _mostCommonText(audioFiles, const ['artist']) ??
      _mostCommonText(audioFiles, const ['creator']) ??
      itemArtist;

  final tracks = <DownloadTrack>[];
  for (final file in audioFiles) {
    final name = '${file['name']}'.trim();
    final base = _baseKey(name);
    final parsedName = _parseFileName(name);
    final rawTitle = _text(file['title']) ?? parsedName.title;
    final trackTitle = _stripArtistSuffix(rawTitle, albumArtist);
    final trackNumber = _intPrefix(file['track']) ?? parsedName.number;
    final explicitTotal = _trackTotal(file['track']);
    final trackTotal = explicitTotal ?? (isAlbum ? audioFiles.length : null);
    tracks.add(
      DownloadTrack(
        id: '$identifier/$name',
        title: trackTitle,
        audioUrl: '$baseUrl/download/$identifier/${_encodePath(name)}',
        format: formatsByBase[base]!,
        artist: _text(file['artist']) ?? _text(file['creator']) ?? albumArtist,
        album: _text(file['album']) ?? albumTitle,
        albumArtist: albumArtist,
        genre: _text(file['genre']) ?? itemGenre,
        year: _year(file['year']) ?? itemYear,
        trackNumber: trackNumber,
        trackTotal: trackTotal,
        durationMs: _durationMs(file['length']),
        sizeBytes: _intValue(file['size']),
        coverUrl: coverUrl,
      ),
    );
  }
  tracks.sort((a, b) {
    final an = a.trackNumber;
    final bn = b.trackNumber;
    if (an != null && bn != null && an != bn) return an.compareTo(bn);
    if (an != null && bn == null) return -1;
    if (an == null && bn != null) return 1;
    return a.id.compareTo(b.id);
  });

  if (!isAlbum) return ArchiveTrackEntry(tracks.single);
  return ArchiveAlbumEntry(
    DownloadAlbum(
      id: identifier,
      title: albumTitle ?? _cleanTitle(itemTitle),
      tracks: List.unmodifiable(tracks),
      artist: albumArtist,
      year: itemYear,
      coverUrl: coverUrl,
      genre: itemGenre,
    ),
  );
}

bool _preferFile({
  required Map<String, dynamic> candidate,
  required DownloadAudioFormat candidateFormat,
  required Map<String, dynamic> current,
  required DownloadAudioFormat currentFormat,
}) {
  if (candidateFormat.index != currentFormat.index) {
    return candidateFormat.index < currentFormat.index;
  }
  final candidateOriginal = _isOriginal(candidate);
  final currentOriginal = _isOriginal(current);
  if (candidateOriginal != currentOriginal) return candidateOriginal;
  return (_intValue(candidate['size']) ?? 0) >
      (_intValue(current['size']) ?? 0);
}

bool _isOriginal(Map<String, dynamic> file) {
  return '${file['source'] ?? ''}'.trim().toLowerCase() == 'original';
}

String? _coverUrl(
  String identifier,
  List<dynamic> rawFiles,
  Set<String> audioBaseNames,
  String baseUrl,
) {
  Map<String, dynamic>? best;
  var bestScore = -1;
  for (final raw in rawFiles) {
    if (raw is! Map) continue;
    final file = raw.cast<String, dynamic>();
    final format = '${file['format'] ?? ''}'.trim().toLowerCase();
    if (format != 'jpeg' && format != 'png' && format != 'tiff') continue;
    final name = '${file['name'] ?? ''}'.trim();
    if (name.isEmpty) continue;
    final lower = name.toLowerCase();
    if (lower.contains('spectrogram') || lower.contains('waveform')) continue;
    if (lower.endsWith('_thumb.jpg') || lower == '__ia_thumb.jpg') continue;
    final baseName = _baseKey(lower);
    if (format == 'png' && audioBaseNames.contains(baseName)) continue;
    final named = RegExp('cover|front|folder|artwork').hasMatch(lower);
    if ('${file['source'] ?? ''}'.toLowerCase() != 'original' && !named) {
      continue;
    }
    final score = (named ? 1 << 50 : 0) + (_intValue(file['size']) ?? 0);
    if (score > bestScore) {
      bestScore = score;
      best = file;
    }
  }
  if (best != null) {
    return '$baseUrl/download/$identifier/${_encodePath('${best['name']}')}';
  }
  // Internet Archive's item thumbnail is a waveform for audio items, so an
  // item without real artwork keeps no cover instead of showing that image.
  return null;
}

String _encodePath(String name) {
  return name.split('/').map(Uri.encodeComponent).join('/');
}

String _baseKey(String name) {
  return _stripQualitySuffix(p.basenameWithoutExtension(name).toLowerCase())
      .trim();
}

String _stripQualitySuffix(String value) {
  final stripped = value.replaceFirst(
    RegExp(
      r'[\s_-]+(?:32|40|48|56|64|80|96|112|128|160|192|224|256|320)'
      r'[\s_-]?(?:kbps?|kb)?$',
      caseSensitive: false,
    ),
    '',
  );
  return stripped.replaceFirst(
    RegExp(r'[\s_-]+vbr$', caseSensitive: false),
    '',
  );
}

String _cleanTitle(String title) {
  var text = title;
  text = text.replaceAll(RegExp(r'[\(\[\{]\s*(?:19|20)\d{2}\s*[\)\]\}]'), ' ');
  text = text.replaceAll(RegExp(r'\bFLAC\b', caseSensitive: false), ' ');
  text = text.replaceAll(RegExp(r'\(\s*\)|\[\s*\]'), ' ');
  text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  text = text.replaceAll(RegExp(r'^[\s\-–—:]+|[\s\-–—:]+$'), '').trim();
  return text.isEmpty ? title : text;
}

({String title, int? number}) _parseFileName(String name) {
  final base = _stripQualitySuffix(p.basenameWithoutExtension(name).trim())
      .trim();
  final match = RegExp(r'^\s*(\d{1,3})(?:\s*[-._)]\s*|\s+)(.+)$')
      .firstMatch(base);
  if (match != null) {
    final number = int.tryParse(match.group(1)!);
    final title = match
        .group(2)!
        .replaceFirst(RegExp(r'^[-._)\s]+'), '')
        .trim();
    return (title: title.isEmpty ? base : title, number: number);
  }
  final vinyl = RegExp(r'^\s*[A-Za-z](\d{1,2})\s*[-._)]\s*(.+)$')
      .firstMatch(base);
  if (vinyl != null) {
    final number = int.tryParse(vinyl.group(1)!);
    final title = vinyl.group(2)!.trim();
    return (title: title.isEmpty ? base : title, number: number);
  }
  return (title: base.isEmpty ? name : base, number: null);
}

String _stripArtistSuffix(String title, String? artist) {
  if (artist == null || artist.trim().isEmpty) return title;
  final trimmedArtist = artist.trim();
  final pattern = RegExp(
    '\\s*[-–—]\\s*${RegExp.escape(trimmedArtist)}\$',
    caseSensitive: false,
  );
  final stripped = title.replaceFirst(pattern, '').trim();
  return stripped.isEmpty ? title : stripped;
}

String? _text(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  if (value is List) {
    final parts = [
      for (final item in value)
        if (item is String && item.trim().isNotEmpty) item.trim(),
    ];
    return parts.isEmpty ? null : parts.join(', ');
  }
  return null;
}

String? _mostCommonText(List<Map<String, dynamic>> files, List<String> keys) {
  final counts = <String, int>{};
  for (final file in files) {
    for (final key in keys) {
      final value = _text(file[key]);
      if (value == null) continue;
      counts.update(value, (count) => count + 1, ifAbsent: () => 1);
      break;
    }
  }
  return _mostCommon(counts);
}

String? _mostCommon(Map<String, int> counts) {
  String? best;
  var bestCount = 0;
  for (final entry in counts.entries) {
    if (entry.value > bestCount) {
      best = entry.key;
      bestCount = entry.value;
    }
  }
  return best;
}

int? _intPrefix(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is! String) return null;
  final match = RegExp(r'\d+').firstMatch(value.trim());
  return match == null ? null : int.tryParse(match.group(0)!);
}

int? _intValue(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is! String) return null;
  final trimmed = value.trim();
  return int.tryParse(trimmed) ?? double.tryParse(trimmed)?.round();
}

int? _trackTotal(Object? value) {
  if (value is! String) return null;
  final match = RegExp(
    r'^\s*\d+\s*(?:/|of)\s*(\d+)',
    caseSensitive: false,
  ).firstMatch(value);
  if (match == null) return null;
  final total = int.tryParse(match.group(1)!);
  return total == null || total <= 0 ? null : total;
}

int? _year(Object? value) {
  if (value == null) return null;
  final match = RegExp(r'\b(1[89]\d{2}|20\d{2})\b').firstMatch('$value');
  return match == null ? null : int.tryParse(match.group(1)!);
}

int? _durationMs(Object? value) {
  if (value == null) return null;
  if (value is num) {
    final ms = (value * 1000).round();
    return ms > 0 ? ms : null;
  }
  final text = '$value'.trim();
  if (text.isEmpty) return null;
  double? seconds;
  if (text.contains(':')) {
    var total = 0.0;
    for (final part in text.split(':')) {
      final parsed = double.tryParse(part.trim());
      if (parsed == null) return null;
      total = total * 60 + parsed;
    }
    seconds = total;
  } else {
    seconds = double.tryParse(text);
  }
  if (seconds == null || seconds <= 0) return null;
  return (seconds * 1000).round();
}
