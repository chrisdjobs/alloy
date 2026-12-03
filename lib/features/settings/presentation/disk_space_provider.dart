import 'package:alloy/core/platform/disk_space.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reads the free space of the device; bootstrap overrides it per platform.
final diskSpaceProvider = Provider<DiskSpace>((ref) => const NoopDiskSpace());

/// Free bytes of the volume that holds the app data, or null when unknown.
final freeDiskSpaceProvider = FutureProvider<int?>((ref) {
  return ref.watch(diskSpaceProvider).freeBytes();
});
