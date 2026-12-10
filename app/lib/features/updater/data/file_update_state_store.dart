import 'dart:convert';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/text_file_store.dart';
import 'package:alloy/features/updater/domain/update_state.dart';

/// [UpdateStateStore] backed by a JSON file in the app support directory.
///
/// A file instead of a settings-table column keeps the updater independent of
/// the settings schema: no migration and no changes to the app's preferences
/// when the updater ships or is removed.
final class FileUpdateStateStore implements UpdateStateStore {
  /// Creates the store around [store].
  new({required this.store, this.path = 'updater/state.json'});

  /// Text file that holds the state.
  final TextFileStore store;

  /// Location inside the app support folder.
  final String path;

  @override
  Future<UpdateState> read() async {
    try {
      final contents = await store.read(path);
      if (contents == null) return const UpdateState();
      final json = jsonDecode(contents);
      if (json is! Map<String, Object?>) return const UpdateState();
      final checkedAt = json['lastCheckedAt'];
      final postponed = json['postponedVersion'];
      return UpdateState(
        lastCheckedAt: checkedAt is String
            ? DateTime.tryParse(checkedAt)?.toUtc()
            : null,
        postponedVersion: postponed is int ? postponed : null,
      );
    } on Exception catch (error, stackTrace) {
      Logger.error(
        'Could not read the updater state',
        error: error,
        stackTrace: stackTrace,
        name: 'updater',
      );
      return const UpdateState();
    }
  }

  @override
  Future<void> write(UpdateState state) async {
    try {
      await store.write(
        path,
        jsonEncode({
          'lastCheckedAt': state.lastCheckedAt?.toUtc().toIso8601String(),
          'postponedVersion': state.postponedVersion,
        }),
      );
    } on Exception catch (error, stackTrace) {
      Logger.error(
        'Could not write the updater state',
        error: error,
        stackTrace: stackTrace,
        name: 'updater',
      );
    }
  }
}
