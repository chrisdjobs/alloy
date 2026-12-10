/// Keeps the periodic background check scheduled in the host.
///
/// The implementation lives in the data layer; the foreground settings switch
/// and the startup wiring only talk to this interface.
abstract interface class UpdateNotificationScheduler {
  /// Registers the daily check, replacing an existing registration.
  Future<void> ensureRegistered();

  /// Removes the daily check.
  Future<void> cancel();
}

/// Scheduler used where the background check does not exist.
final class NoopUpdateNotificationScheduler
    implements UpdateNotificationScheduler {
  /// Creates the no-op scheduler.
  const new();

  @override
  Future<void> ensureRegistered() async {}

  @override
  Future<void> cancel() async {}
}
