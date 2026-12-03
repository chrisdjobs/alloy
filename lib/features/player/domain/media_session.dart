import 'package:alloy/features/player/domain/playback_engine.dart';

/// Starts the platform media session that posts the playback notification.
///
/// Android needs the notification permission before the foreground service can
/// post its notification, so bootstrap starts without the session and the
/// onboarding starts it once the permission is granted.
abstract interface class MediaSession {
  /// Starts the session and returns the engine that replaces the current one.
  ///
  /// Returns null when this platform owns its session already or when the
  /// session was started earlier in this app run.
  Future<PlaybackEngine?> start();
}

/// Session that never needs starting, used outside Android.
final class NoMediaSession implements MediaSession {
  /// Creates the no-op session.
  const new();

  @override
  Future<PlaybackEngine?> start() async => null;
}
