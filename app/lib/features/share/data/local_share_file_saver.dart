import 'package:alloy/core/failure.dart';
import 'package:alloy/core/platform/user_file_saver.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/share/domain/share_artifacts.dart';
import 'package:alloy/features/share/domain/share_audio_format.dart';
import 'package:alloy/features/share/domain/share_file_saver.dart';

/// [ShareFileSaver] that hands the exported files to a [UserFileSaver].
final class LocalShareFileSaver implements ShareFileSaver {
  /// Creates the saver.
  const new({required this.saver});

  /// Writes the files where the listener can find them.
  final UserFileSaver saver;

  @override
  Future<Result<ShareSavedFiles>> save(ShareArtifacts artifacts) async {
    try {
      if (artifacts.hasVideo) {
        final video = await saver.save(
          name: artifacts.videoName!,
          bytes: artifacts.videoBytes!,
          mimeType: 'video/mp4',
        );
        return Ok(ShareSavedFiles(video: video));
      }
      if (!artifacts.hasImage) {
        return const Err(
          Failure.notFound(message: 'The share has no file to save'),
        );
      }
      final image = await saver.save(
        name: artifacts.imageName!,
        bytes: artifacts.imageBytes!,
        mimeType: 'image/png',
      );
      final audio = artifacts.hasAudio
          ? await saver.save(
              name: artifacts.audioName!,
              bytes: artifacts.audioBytes!,
              mimeType:
                  artifacts.audioFormat?.mimeType ??
                  ShareAudioFormat.mp3.mimeType,
            )
          : null;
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
