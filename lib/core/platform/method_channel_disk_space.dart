import 'package:alloy/core/platform/disk_space.dart';
import 'package:flutter/services.dart';

/// [DiskSpace] backed by the `com.dynamjobs.alloy/storage` channel.
final class MethodChannelDiskSpace implements DiskSpace {
  /// Creates the channel reader.
  const new();

  static const _channel = MethodChannel('com.dynamjobs.alloy/storage');

  @override
  Future<int?> freeBytes() async {
    try {
      return await _channel.invokeMethod<int>('freeBytes');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
