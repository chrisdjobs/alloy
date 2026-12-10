import 'dart:async';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/platform/notification_permission.dart';
import 'package:alloy/features/updater/domain/update_manifest.dart';
import 'package:alloy/features/updater/domain/update_providers.dart';
import 'package:alloy/features/updater/domain/update_service.dart';
import 'package:alloy/features/updater/presentation/updater_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'updater_notifier.g.dart';

/// Drives the in-app updater of the web flavor.
///
/// The first read runs the automatic check. It runs at most once every
/// [_automaticInterval]; the timestamp is persisted, so it also holds across
/// launches. The manifest is checked against the base version code of the
/// installed APK: the real code carries the ABI digit (11, 12, 13 for base 1),
/// while `latest.json` publishes only the base.
@Riverpod(keepAlive: true)
class Updater extends _$Updater {
  /// How long the automatic check stays quiet after a check.
  static const Duration _automaticInterval = Duration(hours: 6);

  UpdateCancelToken? _downloadToken;
  var _job = 0;
  var _disposed = false;

  // A notification tap can arrive while the automatic check is already
  // running. The flag makes that check open the dialog when it finds the
  // release, instead of dropping the request.
  var _openRequested = false;

  @override
  UpdaterState build() {
    ref.onDispose(() {
      _disposed = true;
      _downloadToken?.cancel();
    });
    final enabled = ref.watch(updaterEnabledProvider);
    if (!enabled) return const UpdaterState();
    unawaited(Future.microtask(_automaticCheck));
    return const UpdaterState(enabled: true);
  }

  /// Checks for a release on demand; ignores the 6-hour throttle.
  Future<void> check() => _check(automatic: false);

  /// Reopens the update flow after the listener taps the notification.
  ///
  /// A check already running keeps the request and opens the dialog with its
  /// result. Otherwise this checks again: the release may have been postponed
  /// or the cached state may be older than the notification, and the dialog
  /// always needs a manifest.
  Future<void> openFromNotification() async {
    if (state.phase == UpdatePhase.downloading) return;
    if (state.phase == UpdatePhase.checking) {
      _openRequested = true;
      return;
    }
    _openRequested = false;
    await _check(automatic: true, ignorePostponed: true);
  }

  /// Downloads the chosen APK, verifies it and opens the system installer.
  ///
  /// Calling it again with the APK already downloaded skips the download and
  /// retries the install, which is what the button after a permission prompt
  /// does.
  Future<void> installUpdate() async {
    if (!state.enabled) return;
    final path = state.downloadedPath;
    if (path != null) {
      await _install(path);
      return;
    }
    final apk = state.apk;
    if (apk == null || state.phase == UpdatePhase.downloading) return;

    final token = UpdateCancelToken();
    _downloadToken = token;
    state = state.copyWith(
      phase: UpdatePhase.downloading,
      receivedBytes: 0,
      totalBytes: apk.sizeBytes,
      prompt: false,
      failure: null,
    );
    final result = await ref
        .read(updateServiceProvider)
        .download(
          apk,
          cancelToken: token,
          onProgress: (received, total) {
            if (_disposed) return;
            state = state.copyWith(receivedBytes: received, totalBytes: total);
          },
        );
    _downloadToken = null;
    if (_disposed) return;

    if (token.isCancelled) {
      state = state.copyWith(
        phase: UpdatePhase.available,
        receivedBytes: 0,
        totalBytes: 0,
      );
      return;
    }
    final downloaded = result.valueOrNull;
    if (downloaded == null) {
      state = state.copyWith(
        phase: UpdatePhase.failed,
        failure: result.failureOrNull,
      );
      return;
    }
    state = state.copyWith(
      phase: UpdatePhase.readyToInstall,
      downloadedPath: downloaded,
    );
    await _install(downloaded);
  }

  /// Opens the screen where Android grants installs from this app.
  Future<void> openInstallSettings() {
    return ref.read(updateServiceProvider).openInstallSettings();
  }

  /// Stops the running download; the partial file is deleted.
  void cancelDownload() => _downloadToken?.cancel();

  /// Remembers the release the listener does not want to see again soon.
  ///
  /// The automatic check skips this version until a newer one is published.
  /// A manual check still shows it.
  Future<void> postpone() async {
    final manifest = state.manifest;
    if (manifest != null && state.enabled) {
      final store = ref.read(updateStateStoreProvider);
      final saved = await store.read();
      await store.write(saved.copyWith(postponedVersion: manifest.versionCode));
    }
    if (_disposed) return;
    state = state.copyWith(prompt: false, phase: UpdatePhase.available);
  }

  /// Closes a failure or a permission prompt and returns to the release.
  void dismiss() {
    if (_disposed) return;
    state = state.copyWith(
      phase: state.manifest == null ? UpdatePhase.idle : UpdatePhase.available,
      prompt: false,
      failure: null,
      receivedBytes: 0,
      totalBytes: 0,
    );
  }

  Future<void> _automaticCheck() async {
    final store = ref.read(updateStateStoreProvider);
    final saved = await store.read();
    final last = saved.lastCheckedAt;
    if (last != null &&
        DateTime.now().toUtc().difference(last) < _automaticInterval) {
      return;
    }
    await _check(automatic: true);
  }

  Future<void> _check({
    required bool automatic,
    bool ignorePostponed = false,
  }) async {
    if (!state.enabled) return;
    if (state.phase == UpdatePhase.checking ||
        state.phase == UpdatePhase.downloading) {
      return;
    }
    // The first explicit check is a good moment to ask for the permission the
    // daily notification needs; the switch asks too, but the listener may
    // never open this screen.
    if (!automatic) unawaited(_requestNotificationPermission());
    final job = ++_job;
    final service = ref.read(updateServiceProvider);
    final store = ref.read(updateStateStoreProvider);
    final saved = await store.read();
    if (_disposed) return;

    state = state.copyWith(
      phase: UpdatePhase.checking,
      prompt: false,
      failure: null,
      downloadedPath: null,
    );
    final manifestResult = await service.fetchManifest();
    await store.write(saved.copyWith(lastCheckedAt: DateTime.now().toUtc()));
    if (_disposed || job != _job) return;

    final manifest = manifestResult.valueOrNull;
    if (manifest == null) {
      _fail(manifestResult.failureOrNull, automatic: automatic);
      return;
    }
    final installed = await service.installedVersionCode();
    if (_disposed || job != _job) return;
    final installedCode = installed.valueOrNull;
    if (installedCode == null) {
      _fail(installed.failureOrNull, automatic: automatic);
      return;
    }
    if (!isNewerThanInstalled(manifest, installedCode)) {
      _openRequested = false;
      state = automatic
          ? state.copyWith(phase: UpdatePhase.idle, apk: null)
          : state.copyWith(
              phase: UpdatePhase.upToDate,
              manifest: manifest,
              apk: null,
            );
      return;
    }

    final abis = await service.supportedAbis();
    if (_disposed || job != _job) return;
    final apk = apkForDevice(manifest, abis.valueOrNull ?? const <String>[]);
    if (apk == null) {
      _openRequested = false;
      _fail(abis.failureOrNull, automatic: automatic);
      return;
    }
    final prompt =
        _openRequested ||
        (automatic &&
            (ignorePostponed ||
                saved.postponedVersion != manifest.versionCode));
    _openRequested = false;
    state = state.copyWith(
      phase: UpdatePhase.available,
      manifest: manifest,
      apk: apk,
      prompt: prompt,
    );
  }

  /// Asks for the notification permission after an explicit check.
  ///
  /// Nothing is asked when the listener turned the daily alert off, and a
  /// permanent denial only opens the system settings from the app screen, so
  /// the request resolves without another prompt.
  Future<void> _requestNotificationPermission() async {
    final store = ref.read(updateNotificationStoreProvider);
    if (!await store.notificationsEnabled()) return;
    final permission = ref.read(updateNotificationPermissionProvider);
    if (await permission.status() == NotificationPermissionStatus.granted) {
      return;
    }
    await permission.request();
  }

  Future<void> _install(String path) async {
    final service = ref.read(updateServiceProvider);
    if (!await service.canInstallPackages()) {
      if (_disposed) return;
      state = state.copyWith(phase: UpdatePhase.permissionRequired);
      return;
    }
    if (_disposed) return;
    state = state.copyWith(phase: UpdatePhase.installing);
    final result = await service.install(path);
    if (_disposed) return;
    final failure = result.failureOrNull;
    if (failure != null) {
      // Drop the path so the retry downloads again: the cache may have been
      // reclaimed, and a missing APK would otherwise fail forever.
      state = state.copyWith(
        phase: UpdatePhase.failed,
        failure: failure,
        downloadedPath: null,
      );
      return;
    }
    // The system installer runs in another app. If the listener closes it
    // without installing, the verified APK is still here for another try.
    state = state.copyWith(phase: UpdatePhase.readyToInstall);
  }

  void _fail(Failure? failure, {required bool automatic}) {
    if (_disposed) return;
    _openRequested = false;
    // An automatic check must not nag: a broken connection or a missing
    // permission stays silent until the listener asks for updates.
    if (automatic) {
      state = state.copyWith(phase: UpdatePhase.idle);
      return;
    }
    state = state.copyWith(phase: UpdatePhase.failed, failure: failure);
  }
}
