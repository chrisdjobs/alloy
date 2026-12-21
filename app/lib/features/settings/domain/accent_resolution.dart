import 'package:alloy/features/settings/domain/app_settings.dart';

/// Resolves the accent color, as ARGB, for the chosen [source].
///
/// [presetAccent] is the active app icon preset's accent, [defaultAccent] the
/// design default, [accentArgb] the fixed color the listener picked and
/// [coverAccent] the playing track's cover accent. The cover source falls back
/// to the preset accent while there is no cover; the system source keeps the
/// design default until Material You colors are wired.
int resolveAccentArgb({
  required AccentSource source,
  required int presetAccent,
  required int defaultAccent,
  int? accentArgb,
  int? coverAccent,
}) {
  return switch (source) {
    AccentSource.icon => presetAccent,
    AccentSource.system => defaultAccent,
    AccentSource.manual => accentArgb ?? defaultAccent,
    AccentSource.cover => coverAccent ?? presetAccent,
  };
}
