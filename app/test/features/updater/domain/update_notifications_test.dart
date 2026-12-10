import 'package:alloy/features/updater/domain/update_manifest.dart';
import 'package:alloy/features/updater/domain/update_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('announces a newer release once', () async {
    final store = _FakeStore();
    var notifications = 0;
    Future<void> notify(UpdateManifest manifest) async => notifications++;
    const release = UpdateManifest(versionCode: 2, versionName: '0.2.0');

    // Version code 12 is base 1 plus the arm64-v8a digit.
    final first = await notifyAboutNewRelease(
      manifest: release,
      installedVersionCode: 12,
      store: store,
      notify: notify,
    );
    final second = await notifyAboutNewRelease(
      manifest: release,
      installedVersionCode: 12,
      store: store,
      notify: notify,
    );

    expect(first, isTrue);
    expect(second, isFalse);
    expect(notifications, 1);
    expect(store.last, 2);
  });

  test('announces a newer release after the previous one', () async {
    final store = _FakeStore();
    final notified = <int>[];
    Future<void> notify(UpdateManifest manifest) async {
      notified.add(manifest.versionCode);
    }

    for (final version in [2, 3]) {
      final announced = await notifyAboutNewRelease(
        manifest: UpdateManifest(
          versionCode: version,
          versionName: '0.$version.0',
        ),
        installedVersionCode: 12,
        store: store,
        notify: notify,
      );
      expect(announced, isTrue);
    }

    expect(notified, [2, 3]);
    expect(store.last, 3);
  });

  test('stays silent for the installed release', () async {
    final store = _FakeStore();
    var notifications = 0;

    final announced = await notifyAboutNewRelease(
      manifest: const UpdateManifest(versionCode: 1, versionName: '0.1.0'),
      installedVersionCode: 13,
      store: store,
      notify: (manifest) async => notifications++,
    );

    expect(announced, isFalse);
    expect(notifications, 0);
    expect(store.last, isNull);
  });
}

final class _FakeStore implements UpdateNotificationStore {
  int? last;
  bool enabled = true;

  @override
  Future<int?> lastNotifiedVersionCode() async => last;

  @override
  Future<void> setLastNotifiedVersionCode(int versionCode) async {
    last = versionCode;
  }

  @override
  Future<bool> notificationsEnabled() async => enabled;

  @override
  Future<void> setNotificationsEnabled(bool value) async {
    enabled = value;
  }
}
