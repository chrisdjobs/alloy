import 'package:alloy/core/platform/device_audio_files.dart';
import 'package:flutter/services.dart';

/// [DeviceAudioFiles] backed by the `com.dynamjobs.alloy/media_store` channel.
///
/// The Android side answers with the paths the media index knows about; which
/// of them count as music is decided in Dart, so the exclusions have a single
/// source of truth.
final class MediaStoreAudioFiles implements DeviceAudioFiles {
  /// Creates the media index reader.
  const new();

  static const _channel = MethodChannel('com.dynamjobs.alloy/media_store');

  @override
  Future<List<String>> listAudioFiles() async {
    final paths = await _channel.invokeListMethod<String>('listAudioFiles');
    return paths ?? const [];
  }
}
