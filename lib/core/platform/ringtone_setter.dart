/// What happened when the app tried to set the system ringtone.
enum RingtoneOutcome {
  /// The system default ringtone now points at the chosen track.
  applied,

  /// The user has to grant the settings capability from the system screen.
  permissionRequired,

  /// The host cannot change the system ringtone.
  unsupported,

  /// The platform failed while copying or applying the track.
  failed,
}

/// Installs a local audio file as the system ringtone.
///
/// Kept behind an interface because only Android has a system ringtone and
/// the desktop app must answer the action without pretending it worked.
abstract interface class RingtoneSetter {
  /// Copies the audio at [path] into the device ringtones and makes it the
  /// default. [title] names the copy in the system picker.
  Future<RingtoneOutcome> setRingtone({
    required String path,
    required String title,
  });
}

/// [RingtoneSetter] for hosts without a system ringtone and for tests.
final class UnsupportedRingtoneSetter implements RingtoneSetter {
  /// Creates the unsupported setter.
  const new();

  @override
  Future<RingtoneOutcome> setRingtone({
    required String path,
    required String title,
  }) async => RingtoneOutcome.unsupported;
}
