import 'package:alloy/core/failure.dart';
import 'package:alloy/features/updater/domain/update_manifest.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'updater_state.freezed.dart';

/// Stage of the in-app update flow.
enum UpdatePhase {
  /// Nothing checked yet, or the listener closed the result.
  idle,

  /// Reading the release manifest.
  checking,

  /// The installed version is the latest one.
  upToDate,

  /// A newer release was found and is ready to download.
  available,

  /// Downloading and verifying the APK.
  downloading,

  /// The APK is verified and waits for the system installer.
  readyToInstall,

  /// Android has not granted "install unknown apps" yet.
  permissionRequired,

  /// The system installer is opening.
  installing,

  /// Something failed; [UpdaterState.failure] carries the detail.
  failed,
}

/// Everything the updater UI renders.
@freezed
abstract class UpdaterState with _$UpdaterState {
  /// Creates the state of a build.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory UpdaterState({
    /// False when this build has no updater (store flavor, other hosts).
    @Default(false) bool enabled,

    /// Current stage.
    @Default(UpdatePhase.idle) UpdatePhase phase,

    /// Release the check found, when there is one.
    UpdateManifest? manifest,

    /// APK chosen for this device's ABIs.
    UpdateApk? apk,

    /// Verified APK waiting for the installer.
    String? downloadedPath,

    /// Bytes downloaded so far.
    @Default(0) int receivedBytes,

    /// Bytes expected; 0 when the size is still unknown.
    @Default(0) int totalBytes,

    /// Whether the update dialog should open by itself (automatic checks).
    @Default(false) bool prompt,

    /// Detail of the last failure, for the logs and the UI copy.
    Failure? failure,
  }) = _UpdaterState;
}
