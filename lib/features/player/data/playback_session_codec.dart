import 'dart:convert';

import 'package:alloy/features/player/domain/playback_session.dart';
import 'package:alloy/features/player/domain/playback_state.dart';

/// Maps [PlaybackSession] to the key/value rows of the playback table.
///
/// Missing or unknown values decode to the model defaults, so an older or
/// newer database never breaks the app.
abstract final class PlaybackSessionCodec {
  /// Row holding the queue track ids as a JSON array.
  static const trackIdsKey = 'track_ids';

  /// Row holding the index of the current track inside the queue.
  static const queueIndexKey = 'queue_index';

  /// Row holding how far the current track had played, in milliseconds.
  static const positionMsKey = 'position_ms';

  /// Row holding whether shuffle was enabled.
  static const shuffleKey = 'shuffle';

  /// Row holding the [RepeatMode] name.
  static const repeatModeKey = 'repeat_mode';

  /// Rebuilds the session stored in [entries].
  ///
  /// Missing or unknown rows fall back to the values of a default
  /// [PlaybackSession], so the model stays the single source of truth.
  static PlaybackSession decode(Map<String, String> entries) {
    const defaults = PlaybackSession();
    return PlaybackSession(
      trackIds: _decodeTrackIds(entries[trackIdsKey]) ?? defaults.trackIds,
      queueIndex: int.tryParse(entries[queueIndexKey] ?? ''),
      positionMs:
          int.tryParse(entries[positionMsKey] ?? '') ?? defaults.positionMs,
      shuffle: _decodeBool(entries[shuffleKey]) ?? defaults.shuffle,
      repeatMode:
          _decodeEnum(entries[repeatModeKey], RepeatMode.values) ??
          defaults.repeatMode,
    );
  }

  /// Rows to persist for [session]; a null index is simply absent.
  static Map<String, String> encode(PlaybackSession session) {
    final index = session.queueIndex;
    return {
      trackIdsKey: jsonEncode(session.trackIds),
      if (index != null) queueIndexKey: '$index',
      positionMsKey: '${session.positionMs}',
      shuffleKey: session.shuffle ? 'true' : 'false',
      repeatModeKey: session.repeatMode.name,
    };
  }

  static List<String>? _decodeTrackIds(String? value) {
    if (value == null) return null;
    try {
      final decoded = jsonDecode(value);
      if (decoded is! List) return null;
      return [
        for (final id in decoded)
          if (id is String) id,
      ];
    } on FormatException {
      return null;
    }
  }

  static bool? _decodeBool(String? value) {
    return switch (value) {
      'true' => true,
      'false' => false,
      _ => null,
    };
  }

  static T? _decodeEnum<T extends Enum>(String? value, List<T> values) {
    if (value == null) return null;
    for (final candidate in values) {
      if (candidate.name == value) return candidate;
    }
    return null;
  }
}
