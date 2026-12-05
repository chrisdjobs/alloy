import 'package:alloy/core/platform/ringtone_setter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sets the system ringtone; bootstrap swaps in the Android implementation.
final ringtoneSetterProvider = Provider<RingtoneSetter>(
  (ref) => const UnsupportedRingtoneSetter(),
);
