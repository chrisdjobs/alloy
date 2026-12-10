import 'dart:convert';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/result.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'update_manifest.freezed.dart';

/// One APK of a published release.
@freezed
abstract class UpdateApk with _$UpdateApk {
  /// Creates the APK entry.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory UpdateApk({
    /// Android ABI it is built for: `armeabi-v7a`, `arm64-v8a` or `x86_64`.
    required String abi,

    /// Download URL on the GitHub release.
    required Uri url,

    /// Lowercase SHA-256 of the APK file.
    required String sha256,

    /// Size of the APK in bytes.
    required int sizeBytes,
  }) = _UpdateApk;
}

/// Contents of `latest.json`: the newest published release.
@freezed
abstract class UpdateManifest with _$UpdateManifest {
  /// Creates the manifest.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory UpdateManifest({
    /// Base version code, before the per-ABI digit is added.
    required int versionCode,

    /// Version name shown to the user, such as `1.0.1`.
    required String versionName,

    /// Release notes in Markdown.
    @Default('') String notes,

    /// One entry per APK of the release.
    @Default(<UpdateApk>[]) List<UpdateApk> apks,
  }) = _UpdateManifest;
}

/// Distance between two base version codes in the installed APK's version code.
///
/// `android/app/build.gradle.kts` encodes every web APK as
/// `10 * base + ABI digit`, with armeabi-v7a 1, arm64-v8a 2 and x86_64 3.
/// `latest.json` carries the base only.
const int versionCodeAbiStride = 10;

/// Base version code of an installed APK with [installedVersionCode].
///
/// `package_info_plus` reports the real, per-ABI code (11, 12, 13 for 1), so
/// the ABI digit is removed before it is compared with the manifest.
int baseVersionCode(int installedVersionCode) =>
    installedVersionCode ~/ versionCodeAbiStride;

/// Whether [manifest] publishes a release newer than the installed APK.
bool isNewerThanInstalled(UpdateManifest manifest, int installedVersionCode) =>
    manifest.versionCode > baseVersionCode(installedVersionCode);

/// ABIs tried when the device reports one the manifest does not publish.
///
/// Physical phones are covered by arm64-v8a or armeabi-v7a; x86_64 only
/// serves emulators, so ARM comes first.
const List<String> _fallbackAbiOrder = <String>[
  'arm64-v8a',
  'armeabi-v7a',
  'x86_64',
];

/// APK to install on a device that supports [supportedAbis].
///
/// The first device ABI present in the manifest wins, so a 64-bit phone takes
/// the arm64 build and an older 32-bit one takes armeabi-v7a. If none matches,
/// the fallback order picks an ARM build instead of failing the whole update.
/// Returns null only when the manifest has no APKs.
UpdateApk? apkForDevice(UpdateManifest manifest, List<String> supportedAbis) {
  if (manifest.apks.isEmpty) return null;
  final byAbi = <String, UpdateApk>{
    for (final apk in manifest.apks) apk.abi: apk,
  };
  for (final abi in supportedAbis) {
    final apk = byAbi[abi];
    if (apk != null) return apk;
  }
  for (final abi in _fallbackAbiOrder) {
    final apk = byAbi[abi];
    if (apk != null) return apk;
  }
  return manifest.apks.first;
}

/// Parses the body of `latest.json`.
///
/// Everything is validated up front: a release with a malformed URL, hash or
/// size is rejected as a whole instead of failing halfway through a download.
Result<UpdateManifest> parseUpdateManifest(String body) {
  final Object? json;
  try {
    json = jsonDecode(body);
  } on FormatException catch (error, stackTrace) {
    return Err(
      Failure.parse(
        message: 'latest.json is not valid JSON',
        cause: error,
        stackTrace: stackTrace,
      ),
    );
  }
  if (json is! Map<String, Object?>) {
    return const Err(
      Failure.parse(message: 'latest.json must be a JSON object'),
    );
  }

  final versionCode = json['versionCode'];
  final versionName = json['versionName'];
  final notes = json['notes'];
  final apksJson = json['apks'];
  if (versionCode is! int || versionCode < 1) {
    return const Err(
      Failure.parse(message: 'latest.json has no positive versionCode'),
    );
  }
  if (versionName is! String || versionName.isEmpty) {
    return const Err(Failure.parse(message: 'latest.json has no versionName'));
  }
  if (apksJson is! Map<String, Object?> || apksJson.isEmpty) {
    return const Err(Failure.parse(message: 'latest.json has no apks'));
  }

  final apks = <UpdateApk>[];
  for (final entry in apksJson.entries) {
    final value = entry.value;
    if (value is! Map<String, Object?>) {
      return Err(
        Failure.parse(message: 'latest.json apk ${entry.key} is not an object'),
      );
    }
    final url = value['url'];
    final sha256 = value['sha256'];
    final sizeBytes = value['sizeBytes'];
    final uri = url is String ? Uri.tryParse(url) : null;
    if (uri == null || !uri.isScheme('https')) {
      return Err(
        Failure.parse(message: 'latest.json apk ${entry.key} has no https url'),
      );
    }
    if (sha256 is! String || !_sha256Pattern.hasMatch(sha256)) {
      return Err(
        Failure.parse(
          message: 'latest.json apk ${entry.key} has an invalid sha256',
        ),
      );
    }
    if (sizeBytes is! int || sizeBytes <= 0) {
      return Err(
        Failure.parse(
          message: 'latest.json apk ${entry.key} has no positive sizeBytes',
        ),
      );
    }
    apks.add(
      UpdateApk(
        abi: entry.key,
        url: uri,
        sha256: sha256.toLowerCase(),
        sizeBytes: sizeBytes,
      ),
    );
  }

  return Ok(
    UpdateManifest(
      versionCode: versionCode,
      versionName: versionName,
      notes: notes is String ? notes : '',
      apks: apks,
    ),
  );
}

final _sha256Pattern = RegExp(r'^[0-9a-fA-F]{64}$');
