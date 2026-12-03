import 'dart:io';

import 'package:alloy/core/platform/disk_space.dart';

/// [DiskSpace] for Linux, backed by GNU `df`.
final class ProcessDiskSpace implements DiskSpace {
  /// Creates the process reader.
  const new();

  @override
  Future<int?> freeBytes() async {
    try {
      final result = await Process.run('df', [
        '-k',
        '--output=avail',
        Platform.environment['HOME'] ?? '/',
      ]);
      if (result.exitCode != 0) return null;
      final lines = (result.stdout as String).trim().split('\n');
      final kib = int.tryParse(lines.last.trim());
      return kib == null ? null : kib * 1024;
    } on ProcessException {
      return null;
    }
  }
}
