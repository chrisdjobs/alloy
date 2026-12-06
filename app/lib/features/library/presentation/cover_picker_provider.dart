import 'package:alloy/core/platform/cover_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Image picker behind the cover action of the track editor.
///
/// Bootstrap overrides it with the native picker; the no-op fallback keeps
/// widgets working without a host.
final coverPickerProvider = Provider<CoverPicker>((ref) {
  return const NoCoverPicker();
});
