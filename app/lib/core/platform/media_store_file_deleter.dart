import 'package:alloy/core/platform/local_file_deleter.dart';
import 'package:flutter/services.dart';

/// [LocalFileDeleter] backed by the `com.dynamjobs.alloy/media_store` channel.
///
/// Android only lets an app delete media it owns directly; everything else
/// needs the user's consent. The channel tries the direct delete first and
/// asks the system once for every file that is left, so a whole batch costs a
/// single confirmation dialog.
final class MediaStoreFileDeleter implements LocalFileDeleter {
  /// Creates the MediaStore deleter.
  const new();

  static const _channel = MethodChannel('com.dynamjobs.alloy/media_store');

  @override
  Future<List<String>> deleteFiles(Iterable<String> paths) async {
    if (paths.isEmpty) return const [];
    final remaining = await _channel.invokeListMethod<String>(
      'deleteAudioFiles',
      {'paths': paths.toList()},
    );
    if (remaining == null) {
      throw PlatformException(
        code: 'delete_failed',
        message: 'The platform returned no deletion result',
      );
    }
    return remaining;
  }
}
