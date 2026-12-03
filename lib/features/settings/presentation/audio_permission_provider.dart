import 'package:alloy/core/platform/audio_permission.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Permission that grants read access to the local audio files.
///
/// Bootstrap overrides it with the platform implementation; the always-granted
/// fallback keeps widgets and tests working without a host.
final audioPermissionProvider = Provider<AudioPermission>((ref) {
  return const GrantedAudioPermission();
});
