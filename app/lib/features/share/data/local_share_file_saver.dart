import 'dart:typed_data';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/platform/user_file_saver.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/share/domain/share_file_saver.dart';

/// [ShareFileSaver] that hands both files to a [UserFileSaver].
final class LocalShareFileSaver implements ShareFileSaver {
  /// Creates the saver.
  const new({required this.saver});

  /// Writes the files where the listener can find them.
  final UserFileSaver saver;

  @override
  Future<Result<ShareSavedFiles>> save({
    required String imageName,
    required Uint8List imageBytes,
    String? audioName,
    Uint8List? audioBytes,
  }) async {
    try {
      final image = await saver.save(
        name: imageName,
        bytes: imageBytes,
        mimeType: 'image/png',
      );
      final audio = audioName == null || audioBytes == null
          ? null
          : await saver.save(
              name: audioName,
              bytes: audioBytes,
              mimeType: 'audio/mpeg',
            );
      return Ok(ShareSavedFiles(image: image, audio: audio));
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not save the share files',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
