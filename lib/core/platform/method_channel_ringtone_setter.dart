import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/ringtone_setter.dart';
import 'package:flutter/services.dart';

/// [RingtoneSetter] backed by the `com.dynamjobs.alloy/ringtone` channel.
///
/// Android keeps the default ringtone in `Settings.System`, which needs the
/// special `WRITE_SETTINGS` capability. The channel answers
/// `permissionRequired` when the user still has to grant it, so the caller can
/// explain the extra step.
final class MethodChannelRingtoneSetter implements RingtoneSetter {
  /// Creates the channel setter.
  const new();

  static const _channel = MethodChannel('com.dynamjobs.alloy/ringtone');

  @override
  Future<RingtoneOutcome> setRingtone({
    required String path,
    required String title,
  }) async {
    try {
      final outcome = await _channel.invokeMethod<String>('setRingtone', {
        'path': path,
        'title': title,
      });
      return switch (outcome) {
        'applied' => RingtoneOutcome.applied,
        'permissionRequired' => RingtoneOutcome.permissionRequired,
        'unsupported' => RingtoneOutcome.unsupported,
        _ => RingtoneOutcome.failed,
      };
    } on PlatformException catch (error, stackTrace) {
      Logger.error(
        'Could not set the system ringtone',
        error: error,
        stackTrace: stackTrace,
      );
      return RingtoneOutcome.failed;
    } on MissingPluginException catch (error, stackTrace) {
      Logger.error(
        'The ringtone channel is not available',
        error: error,
        stackTrace: stackTrace,
      );
      return RingtoneOutcome.unsupported;
    }
  }
}
