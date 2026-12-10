import 'package:alloy/features/updater/domain/update_manifest.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('version comparison', () {
    test('removes the ABI digit from the installed version code', () {
      // The web flavor ships 10 * base + digit: 11, 12 and 13 for base 1.
      expect(baseVersionCode(11), 1);
      expect(baseVersionCode(12), 1);
      expect(baseVersionCode(13), 1);
      expect(versionCodeAbiStride, 10);
    });

    test('a newer base wins over every installed ABI code', () {
      final manifest = _manifest(versionCode: 2);
      expect(isNewerThanInstalled(manifest, 11), isTrue);
      expect(isNewerThanInstalled(manifest, 12), isTrue);
      expect(isNewerThanInstalled(manifest, 13), isTrue);
    });

    test('the same base is not an update, whatever the ABI digit', () {
      final manifest = _manifest(versionCode: 1);
      expect(isNewerThanInstalled(manifest, 11), isFalse);
      expect(isNewerThanInstalled(manifest, 12), isFalse);
      expect(isNewerThanInstalled(manifest, 13), isFalse);
    });

    test('a build from before the ABI scheme sees the same base as newer', () {
      // Before 10 * base + digit the installed code was the base itself, so a
      // user on that scheme is offered the per-ABI build of the same release.
      expect(isNewerThanInstalled(_manifest(versionCode: 1), 1), isTrue);
    });
  });

  group('APK selection', () {
    test('takes the first ABI in the order the device reports', () {
      final manifest = _manifestWith(['armeabi-v7a', 'arm64-v8a']);
      final apk = apkForDevice(manifest, ['armeabi-v7a', 'arm64-v8a']);
      expect(apk?.abi, 'armeabi-v7a');
    });

    test('falls back to the 32-bit ARM build without arm64', () {
      final manifest = _manifestWith(['armeabi-v7a']);
      final apk = apkForDevice(manifest, [
        'arm64-v8a',
        'armeabi-v7a',
        'armeabi',
      ]);
      expect(apk?.abi, 'armeabi-v7a');
    });

    test('prefers ARM when the device ABI is not published', () {
      // An unknown ABI (a new architecture, or a manifest built without the
      // device's own) still gets the build most phones can run.
      final manifest = _manifestWith(['x86_64', 'armeabi-v7a', 'arm64-v8a']);
      final apk = apkForDevice(manifest, ['riscv64']);
      expect(apk?.abi, 'arm64-v8a');
    });

    test('returns the only APK when it is not in the fallback order', () {
      final manifest = _manifestWith(['mips64']);
      final apk = apkForDevice(manifest, ['x86_64']);
      expect(apk?.abi, 'mips64');
    });

    test('returns null when the manifest has no APKs', () {
      final manifest = _manifest(versionCode: 2, abis: const []);
      expect(apkForDevice(manifest, ['arm64-v8a']), isNull);
    });
  });

  group('parseUpdateManifest', () {
    test('reads a valid release and normalizes the hash', () {
      final result = parseUpdateManifest('''
        {
          "versionCode": 2,
          "versionName": "1.0.1",
          "notes": "- Fixed a bug",
          "apks": {
            "arm64-v8a": {
              "url": "https://github.com/chrisdjobs/alloy/releases/download/v1.0.1/alloy-1.0.1-arm64-v8a.apk",
              "sha256": "${'A' * 64}",
              "sizeBytes": 28067736
            }
          }
        }
      ''');

      expect(result.isOk, isTrue);
      final manifest = result.valueOrNull!;
      expect(manifest.versionCode, 2);
      expect(manifest.versionName, '1.0.1');
      expect(manifest.notes, '- Fixed a bug');
      expect(manifest.apks.single.abi, 'arm64-v8a');
      expect(manifest.apks.single.sha256, 'a' * 64);
    });

    test('rejects an invalid sha256', () {
      final result = parseUpdateManifest(_json(sha256: 'not-a-hash'));
      expect(result.isErr, isTrue);
    });

    test('rejects a non-https download URL', () {
      final result = parseUpdateManifest(
        _json(url: 'http://example.test/alloy.apk'),
      );
      expect(result.isErr, isTrue);
    });

    test('rejects a body that is not a JSON object', () {
      expect(parseUpdateManifest('[]').isErr, isTrue);
      expect(parseUpdateManifest('not json').isErr, isTrue);
    });
  });
}

UpdateManifest _manifest({
  required int versionCode,
  List<String> abis = const ['arm64-v8a'],
}) {
  return UpdateManifest(
    versionCode: versionCode,
    versionName: '1.0.$versionCode',
    apks: _apks(abis),
  );
}

UpdateManifest _manifestWith(List<String> abis) {
  return UpdateManifest(
    versionCode: 2,
    versionName: '1.0.1',
    apks: _apks(abis),
  );
}

List<UpdateApk> _apks(List<String> abis) {
  return [
    for (final abi in abis)
      UpdateApk(
        abi: abi,
        url: Uri.parse('https://example.test/alloy-$abi.apk'),
        sha256: 'a' * 64,
        sizeBytes: 1024,
      ),
  ];
}

String _json({String? sha256, String? url}) {
  return '''
    {
      "versionCode": 2,
      "versionName": "1.0.1",
      "apks": {
        "arm64-v8a": {
          "url": "${url ?? 'https://example.test/alloy.apk'}",
          "sha256": "${sha256 ?? 'a' * 64}",
          "sizeBytes": 1024
        }
      }
    }
  ''';
}
