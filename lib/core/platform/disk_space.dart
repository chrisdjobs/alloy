/// Reads the free space of the volume that holds the app data.
abstract interface class DiskSpace {
  /// Free bytes on the volume, or null when the host cannot report it.
  Future<int?> freeBytes();
}

/// [DiskSpace] for hosts that cannot report free space.
final class NoopDiskSpace implements DiskSpace {
  /// Creates the no-op reader.
  const new();

  @override
  Future<int?> freeBytes() async => null;
}
