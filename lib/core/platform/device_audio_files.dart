/// Lists the audio files of the whole device.
///
/// Separate from `LocalAudioFiles` because only some platforms index the
/// device media; the folder reader stays the only path on desktop.
abstract interface class DeviceAudioFiles {
  /// Absolute paths of every audio file the platform indexes.
  Future<List<String>> listAudioFiles();
}
