import 'package:alloy/core/platform/audio_permission.dart';
import 'package:permission_handler/permission_handler.dart';

/// [AudioPermission] backed by `permission_handler` on Android.
final class PermissionHandlerAudioPermission implements AudioPermission {
  /// Creates the Android permission adapter.
  const new();

  @override
  Future<AudioPermissionStatus> status() async {
    final audio = await Permission.audio.status;
    if (audio.isGranted || audio.isLimited) {
      return AudioPermissionStatus.granted;
    }
    final storage = await Permission.storage.status;
    if (storage.isGranted || storage.isLimited) {
      return AudioPermissionStatus.granted;
    }
    if (audio.isPermanentlyDenied || storage.isPermanentlyDenied) {
      return AudioPermissionStatus.permanentlyDenied;
    }
    return AudioPermissionStatus.denied;
  }

  @override
  Future<AudioPermissionStatus> request() async {
    try {
      final current = await status();
      if (current == AudioPermissionStatus.granted) return current;
      final audio = await Permission.audio.request();
      if (audio.isGranted || audio.isLimited) {
        return AudioPermissionStatus.granted;
      }
      if (audio.isPermanentlyDenied) {
        return AudioPermissionStatus.permanentlyDenied;
      }

      // Below Android 13 there is no media audio permission; ask for the legacy
      // storage permission instead. On newer releases it reports denied.
      final storage = await Permission.storage.request();
      if (storage.isGranted || storage.isLimited) {
        return AudioPermissionStatus.granted;
      }
      if (storage.isPermanentlyDenied) {
        return AudioPermissionStatus.permanentlyDenied;
      }
      return AudioPermissionStatus.denied;
    } on Exception {
      // A media button can wake the app without an Activity, where Android
      // cannot show a permission dialog. Keep the scan from failing there.
      return AudioPermissionStatus.denied;
    }
  }

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }
}
