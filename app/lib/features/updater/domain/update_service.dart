import 'package:alloy/core/result.dart';
import 'package:alloy/features/updater/domain/update_manifest.dart';

/// Reports download progress: bytes received and bytes expected.
///
/// The total is 0 when neither the server nor the manifest declares a size.
typedef UpdateProgress = void Function(int received, int total);

/// Lets the UI stop a download that is already running.
final class UpdateCancelToken {
  /// Creates a token that no one has cancelled yet.
  new();

  var _cancelled = false;

  /// Whether [cancel] was called.
  bool get isCancelled => _cancelled;

  /// Asks the running download to stop and delete its partial file.
  void cancel() => _cancelled = true;
}

/// Checks for releases and hands an APK to the system installer.
///
/// Implemented by the data layer with HTTP, `device_info_plus` and a platform
/// channel; tests and the Linux host use a fake or an unavailable one.
abstract interface class UpdateService {
  /// Reads the latest published release.
  Future<Result<UpdateManifest>> fetchManifest();

  /// Real version code of the running APK, ABI digit included.
  Future<Result<int>> installedVersionCode();

  /// ABIs the device can run, most preferred first.
  Future<Result<List<String>>> supportedAbis();

  /// Downloads [apk] into the app cache and verifies its SHA-256.
  ///
  /// The returned path is absolute. A cancelled or failed download leaves no
  /// file behind.
  Future<Result<String>> download(
    UpdateApk apk, {
    UpdateProgress? onProgress,
    UpdateCancelToken? cancelToken,
  });

  /// Whether Android lets this app request package installs.
  Future<bool> canInstallPackages();

  /// Opens the system screen where installs from this app are allowed.
  Future<void> openInstallSettings();

  /// Opens the system package installer for the APK at [path].
  Future<Result<void>> install(String path);
}
