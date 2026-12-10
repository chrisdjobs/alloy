import 'package:flutter/services.dart';

/// Channel shared with `MainActivity` for the system package installer.
const MethodChannel updaterChannel = MethodChannel(
  'com.dynamjobs.alloy/updater',
);

/// Android side of the install flow.
///
/// Kept behind an interface so tests can answer the permission question
/// without a platform channel.
abstract interface class ApkInstaller {
  /// Whether the app may start package installs (`REQUEST_INSTALL_PACKAGES`).
  Future<bool> canInstallPackages();

  /// Opens the screen that grants installs from this app.
  Future<void> openInstallSettings();

  /// Opens the system installer for the APK at [path].
  Future<void> install(String path);
}

/// [ApkInstaller] backed by the `com.dynamjobs.alloy/updater` channel.
///
/// The APK travels as a content URI through the FileProvider declared only in
/// the web flavor's manifest, so the installer can read it.
final class MethodChannelApkInstaller implements ApkInstaller {
  /// Creates the installer around [channel].
  const new({this.channel = updaterChannel});

  /// Channel that reaches `MainActivity`.
  final MethodChannel channel;

  @override
  Future<bool> canInstallPackages() async {
    return await channel.invokeMethod<bool>('canInstallPackages') ?? false;
  }

  @override
  Future<void> openInstallSettings() {
    return channel.invokeMethod<void>('openInstallSettings');
  }

  @override
  Future<void> install(String path) {
    return channel.invokeMethod<void>('installApk', {'path': path});
  }
}
