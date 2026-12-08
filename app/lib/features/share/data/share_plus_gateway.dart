import 'dart:ui' show Rect;

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/platform/temp_file_writer.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/share/domain/share_gateway.dart';
import 'package:share_plus/share_plus.dart';

/// [ShareGateway] backed by the platform share sheet of `share_plus`.
final class SharePlusGateway implements ShareGateway {
  /// Creates the gateway.
  ///
  /// [tempFiles] writes the bytes to real files before sharing, so the
  /// receiving app gets an attachment instead of an in-memory payload.
  const new({required this.tempFiles});

  /// Writes the share files into the temporary area.
  final TempFileWriter tempFiles;

  @override
  bool get supported => true;

  @override
  Future<Result<void>> shareFiles(
    List<ShareFile> files, {
    String? text,
    String? subject,
    ShareOrigin? origin,
  }) async {
    if (files.isEmpty) {
      return const Err(Failure.unknown(message: 'Nothing to share'));
    }
    try {
      // The files live in the app cache, so the system can clean them and the
      // user's storage never fills up.
      final xFiles = [
        for (final file in files)
          XFile(
            await tempFiles.write(name: file.name, bytes: file.bytes),
            mimeType: file.mimeType,
            name: file.name,
          ),
      ];
      await SharePlus.instance.share(
        ShareParams(
          files: xFiles,
          fileNameOverrides: [for (final file in files) file.name],
          text: text,
          subject: subject,
          sharePositionOrigin: origin == null
              ? null
              : Rect.fromLTWH(
                  origin.left,
                  origin.top,
                  origin.width,
                  origin.height,
                ),
        ),
      );
      return const Ok<void>(null);
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.unknown(
          message: 'Could not open the share sheet',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
