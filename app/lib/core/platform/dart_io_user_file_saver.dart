import 'dart:io';
import 'dart:typed_data';

import 'package:alloy/core/platform/user_file_saver.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// [UserFileSaver] writing into an `Alloy` folder of the user's storage.
final class DartIoUserFileSaver implements UserFileSaver {
  /// Creates the saver.
  ///
  /// [useDownloads] prefers the downloads folder. Android has no downloads
  /// concept, so bootstrap asks for the app's external storage there.
  const new({this.useDownloads = true});

  /// Whether the downloads folder is preferred over app storage.
  final bool useDownloads;

  @override
  Future<String> save({
    required String name,
    required Uint8List bytes,
    String mimeType = 'application/octet-stream',
  }) async {
    final base = await _baseDirectory();
    final folder = Directory(p.join(base.path, 'Alloy'));
    await folder.create(recursive: true);
    final file = File(p.join(folder.path, name));
    await file.writeAsBytes(bytes, flush: true);
    return folder.path;
  }

  Future<Directory> _baseDirectory() async {
    if (useDownloads) {
      try {
        final downloads = await getDownloadsDirectory();
        if (downloads != null) return downloads;
        // path_provider reports a platform without downloads this way.
        // ignore: avoid_catching_errors
      } on UnsupportedError {
        // The platform has no downloads concept; app storage is next.
      }
    }
    try {
      final external = await getExternalStorageDirectory();
      if (external != null) return external;
      // path_provider reports a platform without app storage this way.
      // ignore: avoid_catching_errors
    } on UnsupportedError {
      // Desktop platforms without app storage fall back to documents.
    }
    return await getApplicationDocumentsDirectory();
  }
}
