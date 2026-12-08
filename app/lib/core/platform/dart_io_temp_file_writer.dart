import 'dart:io';
import 'dart:typed_data';

import 'package:alloy/core/platform/temp_file_writer.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// [TempFileWriter] writing into a `share` folder of the app cache.
///
/// The cache is temporary: the system may delete it whenever it needs space,
/// and uninstalling the app removes it, so sharing never fills the user's
/// storage.
final class DartIoTempFileWriter implements TempFileWriter {
  /// Creates the writer.
  const new();

  @override
  Future<String> write({required String name, required Uint8List bytes}) async {
    final base = await getTemporaryDirectory();
    final folder = Directory(p.join(base.path, 'share'));
    await folder.create(recursive: true);
    final file = File(p.join(folder.path, name));
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}
