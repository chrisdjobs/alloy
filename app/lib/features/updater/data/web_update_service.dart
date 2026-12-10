import 'dart:async';
import 'dart:convert';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/file_downloader.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/updater/data/apk_installer.dart';
import 'package:alloy/features/updater/domain/update_config.dart';
import 'package:alloy/features/updater/domain/update_manifest.dart';
import 'package:alloy/features/updater/domain/update_service.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;

/// [UpdateService] for the web flavor: GitHub release plus system installer.
final class WebUpdateService implements UpdateService {
  /// Creates the service.
  ///
  /// The optional functions exist for tests; production uses the defaults of
  /// `device_info_plus`, `package_info_plus` and the method channel installer.
  new({
    required this.client,
    required this.downloader,
    this.manifestUrl = updateManifestUrl,
    this.installer = const MethodChannelApkInstaller(),
    Future<List<String>> Function()? supportedAbis,
    Future<int> Function()? installedVersionCode,
  }) : _supportedAbis = supportedAbis ?? _androidAbis,
       _installedVersionCode = installedVersionCode ?? _packageVersionCode;

  /// HTTP client for the manifest.
  final http.Client client;

  /// Fetches the APK into the cache and checks its hash.
  final FileDownloader downloader;

  /// Manifest to read.
  final String manifestUrl;

  /// Bridge to the system package installer.
  final ApkInstaller installer;

  final Future<List<String>> Function() _supportedAbis;
  final Future<int> Function() _installedVersionCode;

  @override
  Future<Result<UpdateManifest>> fetchManifest() async {
    try {
      final response = await client
          .get(Uri.parse(manifestUrl))
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        return Err(
          Failure.io(
            message:
                'The release manifest answered HTTP '
                '${response.statusCode}',
          ),
        );
      }
      return parseUpdateManifest(utf8.decode(response.bodyBytes));
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not read the release manifest',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<int>> installedVersionCode() async {
    try {
      return Ok(await _installedVersionCode());
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not read the installed version code',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<List<String>>> supportedAbis() async {
    try {
      return Ok(await _supportedAbis());
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not read the supported ABIs',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<String>> download(
    UpdateApk apk, {
    UpdateProgress? onProgress,
    UpdateCancelToken? cancelToken,
  }) {
    final name = p.basename(apk.url.path);
    return downloader.download(
      url: apk.url,
      fileName: name.endsWith('.apk') ? name : 'alloy-${apk.abi}.apk',
      sha256: apk.sha256,
      sizeBytes: apk.sizeBytes,
      onProgress: onProgress,
      isCancelled: cancelToken == null ? null : () => cancelToken.isCancelled,
    );
  }

  @override
  Future<bool> canInstallPackages() async {
    try {
      return await installer.canInstallPackages();
    } on Exception catch (error, stackTrace) {
      Logger.error(
        'Could not read the install permission',
        error: error,
        stackTrace: stackTrace,
        name: 'updater',
      );
      return false;
    }
  }

  @override
  Future<void> openInstallSettings() async {
    try {
      await installer.openInstallSettings();
    } on Exception catch (error, stackTrace) {
      Logger.error(
        'Could not open the install settings',
        error: error,
        stackTrace: stackTrace,
        name: 'updater',
      );
    }
  }

  @override
  Future<Result<void>> install(String path) async {
    try {
      await installer.install(path);
      return const Ok<void>(null);
    } on PlatformException catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: error.message ?? 'The installer refused the APK',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not open the system installer',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  static Future<List<String>> _androidAbis() async {
    final info = await DeviceInfoPlugin().androidInfo;
    return info.supportedAbis;
  }

  static Future<int> _packageVersionCode() async {
    final info = await PackageInfo.fromPlatform();
    final code = int.tryParse(info.buildNumber);
    if (code == null) {
      throw FormatException(
        'package_info_plus reported a non-numeric build number',
        info.buildNumber,
      );
    }
    return code;
  }
}
