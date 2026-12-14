/// How the playing app can reach the audio output.
enum AudioOutputMode {
  /// The engine lists the available outputs and switches between them.
  selectable,

  /// The host lists the connected outputs, but only the system decides which
  /// one carries the sound.
  systemManaged,

  /// The platform exposes no audio outputs.
  unsupported,
}

/// Kind of device behind an [AudioOutput].
///
/// The UI labels an output with its [AudioOutput.name] when the host provides
/// one, and with the localized name of this kind otherwise.
enum AudioOutputKind {
  /// Let the platform pick the output.
  automatic,

  /// The device's own loudspeaker.
  speaker,

  /// Wired headphones or a headset.
  headphones,

  /// A Bluetooth headset or speaker.
  bluetooth,

  /// A wired USB audio device.
  usb,

  /// Any other output, such as HDMI.
  other,
}

/// One place the sound can come out of.
final class AudioOutput {
  /// Creates an output.
  const new({
    required this.id,
    this.name = '',
    this.kind = AudioOutputKind.other,
    this.current = false,
  });

  /// Identifier the backend understands; opaque to the UI.
  final String id;

  /// Name the host reports, empty when it only knows the kind.
  final String name;

  /// What kind of device it is.
  final AudioOutputKind kind;

  /// Whether the sound goes out through this output right now.
  ///
  /// System-managed hosts guess it from the connected devices: Android has no
  /// public API for the active media route.
  final bool current;
}
