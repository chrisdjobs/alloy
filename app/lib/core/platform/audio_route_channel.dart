import 'package:flutter/services.dart';

/// Kind of device behind a [HostAudioOutput].
enum HostAudioOutputType {
  /// The device's own loudspeaker.
  speaker,

  /// Wired headphones or a headset.
  headphones,

  /// A Bluetooth headset, speaker or broadcast.
  bluetooth,

  /// A wired USB audio device.
  usb,

  /// Any other output, such as HDMI.
  other,
}

/// One audio output the host reports as connected.
final class HostAudioOutput {
  /// Creates an output.
  const new({
    required this.id,
    this.name = '',
    this.type = HostAudioOutputType.other,
    this.active = false,
  });

  /// Identifier the host understands; opaque to the app.
  final String id;

  /// Name the host reports, empty when it has none.
  final String name;

  /// What kind of device it is.
  final HostAudioOutputType type;

  /// Whether the host guesses the sound goes out through this output.
  ///
  /// Android has no public API for the active media route, so the host picks
  /// the connected device with the highest routing priority.
  final bool active;
}

/// Reads the audio outputs the host knows about.
///
/// Only Android offers this list; the desktop builds answer [available]
/// false and keep the engine's own device switching.
abstract interface class AudioRouteChannel {
  /// Whether the host can report the audio route at all.
  bool get available;

  /// Connected outputs, or null when the host could not answer.
  Future<List<HostAudioOutput>?> outputs();

  /// Opens the system screen where the sound output is chosen.
  ///
  /// Returns false when the host has no such screen or it could not open it.
  Future<bool> openSoundSettings();
}

/// [AudioRouteChannel] for hosts without a system audio route and for tests.
final class UnsupportedAudioRouteChannel implements AudioRouteChannel {
  /// Creates the unsupported channel.
  const new();

  @override
  bool get available => false;

  @override
  Future<List<HostAudioOutput>?> outputs() async => null;

  @override
  Future<bool> openSoundSettings() async => false;
}

/// [AudioRouteChannel] backed by the `com.dynamjobs.alloy/audio_route` channel.
final class MethodChannelAudioRouteChannel implements AudioRouteChannel {
  /// Creates the channel-backed reader.
  const new();

  static const _channel = MethodChannel('com.dynamjobs.alloy/audio_route');

  @override
  bool get available => true;

  @override
  Future<List<HostAudioOutput>?> outputs() async {
    try {
      final raw = await _channel.invokeListMethod<Object?>('listOutputs');
      if (raw == null) return null;
      final outputs = <HostAudioOutput>[];
      for (final entry in raw) {
        if (entry is! Map) continue;
        final output = _outputOf(entry);
        if (output != null) outputs.add(output);
      }
      return outputs;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<bool> openSoundSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openSoundSettings') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static HostAudioOutput? _outputOf(Map<Object?, Object?> output) {
    final id = output['id'];
    if (id is! String || id.isEmpty) return null;
    return HostAudioOutput(
      id: id,
      name: output['name'] as String? ?? '',
      type: _typeOf(output['type']),
      active: output['active'] == true,
    );
  }

  static HostAudioOutputType _typeOf(Object? type) {
    return switch (type) {
      'speaker' => HostAudioOutputType.speaker,
      'headphones' => HostAudioOutputType.headphones,
      'bluetooth' => HostAudioOutputType.bluetooth,
      'usb' => HostAudioOutputType.usb,
      _ => HostAudioOutputType.other,
    };
  }
}
