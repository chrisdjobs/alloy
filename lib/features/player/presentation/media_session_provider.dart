import 'package:alloy/features/player/domain/media_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Starts the media session that posts the playback notification.
///
/// Bootstrap overrides it on Android with the platform starter; elsewhere the
/// platform already owns its session, so there is nothing to start.
final mediaSessionProvider = Provider<MediaSession>(
  (ref) => const NoMediaSession(),
);
