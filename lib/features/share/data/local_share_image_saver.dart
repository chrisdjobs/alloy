import 'dart:typed_data';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/platform/user_file_saver.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/share/domain/share_image_saver.dart';

/// [ShareImageSaver] that hands the image to a [UserFileSaver].
final class LocalShareImageSaver implements ShareImageSaver {
  /// Creates the saver.
  const new({required this.saver});

  /// Writes the image where the listener can find it.
  final UserFileSaver saver;

  @override
  Future<Result<String>> save({
    required String name,
    required Uint8List bytes,
  }) async {
    try {
      return Ok(await saver.save(name: name, bytes: bytes));
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not save the share image',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
