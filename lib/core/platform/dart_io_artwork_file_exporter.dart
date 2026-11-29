import 'dart:io';
import 'dart:typed_data';

import 'package:alloy/core/platform/artwork_file_exporter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// [ArtworkFileExporter] writing covers to a subdirectory of the app cache.
final class DartIoArtworkFileExporter implements ArtworkFileExporter {
  /// Stores files in [folder] under the application cache.
  new({String folder = 'notification_art'}) : _folderName = folder;

  final String _folderName;
  Directory? _folder;

  @override
  Future<Uri> export(String key, Uint8List bytes) async {
    if (!_validKey.hasMatch(key)) {
      throw ArgumentError.value(key, 'key', 'Not a valid artwork key');
    }
    final folder = await _directory();
    final file = File(p.join(folder.path, '$key.jpg'));
    await file.writeAsBytes(bytes, flush: true);
    return Uri.file(file.path);
  }

  Future<Directory> _directory() async {
    final cached = _folder;
    if (cached != null) return cached;
    final base = await getApplicationCacheDirectory();
    final folder = Directory(p.join(base.path, _folderName));
    await folder.create(recursive: true);
    return _folder = folder;
  }
}

/// Keys are content hashes produced by the artwork pipeline.
final _validKey = RegExp(r'^[a-zA-Z0-9_-]+$');
