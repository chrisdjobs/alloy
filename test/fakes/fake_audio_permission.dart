import 'package:alloy/core/platform/audio_permission.dart';

/// [AudioPermission] with configurable answers.
final class FakeAudioPermission implements AudioPermission {
  /// Status returned by [request].
  AudioPermissionStatus requestStatus = AudioPermissionStatus.granted;

  /// Status returned by [status].
  AudioPermissionStatus currentStatus = AudioPermissionStatus.granted;

  /// Number of [request] calls.
  int calls = 0;

  /// Number of [openSettings] calls.
  int openSettingsCalls = 0;

  @override
  Future<AudioPermissionStatus> status() async => currentStatus;

  @override
  Future<AudioPermissionStatus> request() async {
    calls++;
    return requestStatus;
  }

  @override
  Future<void> openSettings() async {
    openSettingsCalls++;
  }
}
