import 'dart:typed_data';

import 'package:alloy/core/platform/user_file_saver.dart';
import 'package:public_file_saver/public_file_saver.dart';

/// [UserFileSaver] publishing into the public Downloads folder.
///
/// Android 10+ writes through MediaStore and needs no permission; Linux uses
/// the XDG Downloads directory. The `Alloy` subfolder keeps what the listener
/// saved visible to the gallery and other apps instead of hiding it inside the
/// app's private storage.
final class PublicFileUserFileSaver implements UserFileSaver {
  /// Creates the saver.
  const new();

  /// Folder created inside Downloads.
  static const String folder = 'Alloy';

  @override
  Future<String> save({
    required String name,
    required Uint8List bytes,
    String mimeType = 'application/octet-stream',
  }) async {
    final saved = await PublicFileSaver().save(
      bytes: bytes,
      fileName: name,
      mimeType: mimeType,
      subDir: folder,
    );
    if (saved == null || !saved.isSuccess) {
      throw Exception('Could not save $name to the public Downloads folder');
    }
    return saved.path ?? saved.uri!;
  }
}
