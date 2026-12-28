import 'package:flutter/services.dart';

/// Audio file another app asked Alloy to open.
final class OpenedAudio {
  /// Creates an opened audio reference.
  const new({required this.uri, this.path});

  /// URI the system handed to the app.
  final String uri;

  /// Absolute path of the file when it can be derived from [uri]; null when the
  /// file is only reachable through the URI grant.
  final String? path;
}

/// Receives audio files the system opens with Alloy.
///
/// Only Android receives them through the `com.dynamjobs.alloy/open_audio`
/// channel; other hosts and tests keep the no-op [UnsupportedOpenAudioChannel].
abstract interface class OpenAudioChannel {
  /// Returns the audio file waiting to be opened, if one arrived, and clears it
  /// so it is delivered only once.
  Future<OpenedAudio?> takePendingOpen();

  /// Registers [handler] for files that arrive while the app runs; null stops
  /// forwarding them.
  void setOpenHandler(Future<void> Function(OpenedAudio audio)? handler);
}

/// [OpenAudioChannel] for hosts that never open external audio and tests.
final class UnsupportedOpenAudioChannel implements OpenAudioChannel {
  /// Creates the unsupported channel.
  const new();

  @override
  Future<OpenedAudio?> takePendingOpen() async => null;

  @override
  void setOpenHandler(Future<void> Function(OpenedAudio audio)? handler) {}
}

/// [OpenAudioChannel] backed by the Android `ExternalAudioChannel`.
final class MethodChannelOpenAudioChannel implements OpenAudioChannel {
  /// Creates the channel.
  const new();

  static const _channel = MethodChannel('com.dynamjobs.alloy/open_audio');

  @override
  Future<OpenedAudio?> takePendingOpen() async {
    try {
      final pending = await _channel.invokeMapMethod<String, Object?>(
        'takePendingOpen',
      );
      if (pending == null) return null;
      final uri = pending['uri'];
      if (uri is! String) return null;
      final path = pending['path'];
      return OpenedAudio(uri: uri, path: path is String ? path : null);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  void setOpenHandler(Future<void> Function(OpenedAudio audio)? handler) {
    if (handler == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'opened') return null;
      final pending = await takePendingOpen();
      if (pending != null) await handler(pending);
      return null;
    });
  }
}
