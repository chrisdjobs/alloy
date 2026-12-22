import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:path/path.dart' as p;

/// Parsed Internet Archive item: either a multi-track album or a single track.
sealed class ArchiveEntry {
  const new();
}

/// An item that holds several FLAC tracks.
final class ArchiveAlbumEntry extends ArchiveEntry {
  /// Creates an album entry.
  const new(this.album);

  /// The parsed album.
  final DownloadAlbum album;
}

/// An item that holds a single FLAC track.
final class ArchiveTrackEntry extends ArchiveEntry {
  /// Creates a track entry.
  const new(this.track);

  /// The parsed track.
  final DownloadTrack track;
}

/// Reads an item from the `/metadata/{identifier}` payload.
///
/// Returns null when the item is unavailable, has no FLAC files or is not an
/// audio item.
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

  final flacFiles = <Map<String, dynamic>>[];
  final flacBaseNames = <String>{};
  for (final raw in rawFiles) {
    if (raw is! Map) continue;
    final file = raw.cast<String, dynamic>();
    final format = '${file['format'] ?? ''}'.trim().toLowerCase();
    final name = '${file['name'] ?? ''}'.trim();
    if (format == 'flac' && name.isNotEmpty) {
      flacFiles.add(file);
      flacBaseNames.add(p.basenameWithoutExtension(name).toLowerCase());
    }
  }
  if (flacFiles.isEmpty) return null;

  final isAlbum = flacFiles.length > 1;
  final itemTitle = _text(meta['title']) ?? identifier;
  final itemArtist = _text(meta['creator']);
  final itemYear =
      _year(meta['year']) ?? _year(meta['date']) ?? _year(meta['publicdate']);
  final itemGenre = _text(meta['genre']);
  final coverUrl = _coverUrl(identifier, rawFiles, flacBaseNames, baseUrl);

  final fileAlbums = <String, int>{};
  for (final file in flacFiles) {
    final album = _text(file['album']);
    if (album != null) {
      fileAlbums.update(album, (count) => count + 1, ifAbsent: () => 1);
    }
  }
  final albumTitle = isAlbum
      ? (_mostCommon(fileAlbums) ?? _cleanTitle(itemTitle))
      : _mostCommon(fileAlbums);
  final albumArtist = itemArtist ?? _firstText(flacFiles, const ['artist']);

  final tracks = <DownloadTrack>[];
  for (final file in flacFiles) {
    final name = '${file['name']}'.trim();
    final parsedName = _parseFileName(name);
    final rawTitle = _text(file['title']) ?? parsedName.title;
    final trackTitle = _stripArtistSuffix(rawTitle, albumArtist);
    final trackNumber = _intPrefix(file['track']) ?? parsedName.number;
    final explicitTotal = _trackTotal(file['track']);
    final trackTotal = explicitTotal ?? (isAlbum ? flacFiles.length : null);
    tracks.add(
      DownloadTrack(
        id: '$identifier/$name',
        title: trackTitle,
        audioUrl: '$baseUrl/download/$identifier/${_encodePath(name)}',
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

String _coverUrl(
  String identifier,
  List<dynamic> rawFiles,
  Set<String> flacBaseNames,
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
    if (lower.contains('spectrogram')) continue;
    if (lower.endsWith('_thumb.jpg') || lower == '__ia_thumb.jpg') continue;
    final baseName = p.basenameWithoutExtension(lower);
    if (format == 'png' && flacBaseNames.contains(baseName)) continue;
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
  return '$baseUrl/services/img/$identifier';
}

String _encodePath(String name) {
  return name.split('/').map(Uri.encodeComponent).join('/');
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
  final base = p.basenameWithoutExtension(name).trim();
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

String? _firstText(List<Map<String, dynamic>> files, List<String> keys) {
  for (final file in files) {
    for (final key in keys) {
      final value = _text(file[key]);
      if (value != null) return value;
    }
  }
  return null;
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
  final parts = value.split('/');
  if (parts.length < 2) return null;
  return _intPrefix(parts[1]);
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
