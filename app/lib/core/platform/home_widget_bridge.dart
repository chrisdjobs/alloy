import 'package:flutter/services.dart';

/// Control pressed on the home-screen widget.
enum HomeWidgetAction {
  /// Play or pause the current track.
  togglePlayPause,

  /// Skip to the next track.
  next,

  /// Skip to the previous track.
  previous,
}

/// Mirrors playback and appearance to the host's home-screen widget and
/// forwards widget controls back to the app.
///
/// Only Android has a home-screen widget; other hosts and tests get the no-op
/// [UnsupportedHomeWidgetBridge].
abstract interface class HomeWidgetBridge {
  /// Mirrors the current track and playback state.
  ///
  /// [positionMs] is the elapsed time; [durationMs] is null when the track
  /// reports no length, which the widget renders as a placeholder.
  Future<void> updatePlayback({
    required String title,
    required String artist,
    required bool playing,
    required int positionMs,
    required int? durationMs,
  });

  /// Mirrors the resolved appearance options.
  ///
  /// The option strings are the enum names the widget host understands:
  /// [shape] is `bar`, `square` or `coverEdge`; [background] is `coverColor`,
  /// `blurredCover`, `dark` or `translucent`; [playButton] is `white` or
  /// `accent`. [accentArgb] is the resolved accent, not the stored setting.
  Future<void> updateAppearance({
    required String shape,
    required String background,
    required String playButton,
    required int accentArgb,
    required bool coverEnabled,
    required bool previousNextEnabled,
    required bool timeEnabled,
  });

  /// Mirrors the current track's cover for the widget.
  ///
  /// [cover] is the encoded cover image and [backdrop] the tiny pre-blurred
  /// version used by the blurred background; both are null when the track has
  /// no cover, which clears the artwork. [backdropColorArgb] is the darkened
  /// dominant color used by the cover-color background.
  Future<void> updateCover({
    required Uint8List? cover,
    required Uint8List? backdrop,
    required int? backdropColorArgb,
  });

  /// Registers the [handler] for controls pressed on the widget; null stops
  /// forwarding them.
  void setActionHandler(
    Future<void> Function(HomeWidgetAction action)? handler,
  );
}

/// [HomeWidgetBridge] for hosts without a home-screen widget and for tests.
final class UnsupportedHomeWidgetBridge implements HomeWidgetBridge {
  /// Creates the unsupported bridge.
  const new();

  @override
  Future<void> updatePlayback({
    required String title,
    required String artist,
    required bool playing,
    required int positionMs,
    required int? durationMs,
  }) async {}

  @override
  Future<void> updateAppearance({
    required String shape,
    required String background,
    required String playButton,
    required int accentArgb,
    required bool coverEnabled,
    required bool previousNextEnabled,
    required bool timeEnabled,
  }) async {}

  @override
  Future<void> updateCover({
    required Uint8List? cover,
    required Uint8List? backdrop,
    required int? backdropColorArgb,
  }) async {}

  @override
  void setActionHandler(
    Future<void> Function(HomeWidgetAction action)? handler,
  ) {}
}

/// [HomeWidgetBridge] backed by the `com.dynamjobs.alloy/home_widget`
/// channel to the Android Glance widget.
final class MethodChannelHomeWidgetBridge implements HomeWidgetBridge {
  /// Creates the channel bridge.
  const new();

  static const _channel = MethodChannel('com.dynamjobs.alloy/home_widget');

  @override
  Future<void> updatePlayback({
    required String title,
    required String artist,
    required bool playing,
    required int positionMs,
    required int? durationMs,
  }) async {
    try {
      await _channel.invokeMethod<void>('setPlayback', {
        'title': title,
        'artist': artist,
        'playing': playing,
        'positionMs': positionMs,
        'durationMs': durationMs,
      });
    } on PlatformException {
      // The widget is a mirror: a failing host must not disturb playback.
    } on MissingPluginException {
      // Same as above: hosts without the channel simply have no widget.
    }
  }

  @override
  Future<void> updateAppearance({
    required String shape,
    required String background,
    required String playButton,
    required int accentArgb,
    required bool coverEnabled,
    required bool previousNextEnabled,
    required bool timeEnabled,
  }) async {
    try {
      await _channel.invokeMethod<void>('setAppearance', {
        'shape': shape,
        'background': background,
        'playButton': playButton,
        'accentArgb': accentArgb,
        'coverEnabled': coverEnabled,
        'previousNextEnabled': previousNextEnabled,
        'timeEnabled': timeEnabled,
      });
    } on PlatformException {
      // The widget is a mirror: a failing host must not disturb the UI.
    } on MissingPluginException {
      // Same as above: hosts without the channel simply have no widget.
    }
  }

  @override
  Future<void> updateCover({
    required Uint8List? cover,
    required Uint8List? backdrop,
    required int? backdropColorArgb,
  }) async {
    try {
      await _channel.invokeMethod<void>('setCover', {
        'cover': cover,
        'backdrop': backdrop,
        'backdropColorArgb': backdropColorArgb,
      });
    } on PlatformException {
      // The widget is a mirror: a failing host must not disturb the UI.
    } on MissingPluginException {
      // Same as above: hosts without the channel simply have no widget.
    }
  }

  @override
  void setActionHandler(
    Future<void> Function(HomeWidgetAction action)? handler,
  ) {
    if (handler == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'playbackAction') return null;
      final arguments = call.arguments;
      final name = arguments is Map ? arguments['action'] : null;
      final action = _actionOf(name);
      if (action != null) await handler(action);
      return null;
    });
  }

  static HomeWidgetAction? _actionOf(Object? name) {
    return switch (name) {
      'togglePlayPause' => HomeWidgetAction.togglePlayPause,
      'next' => HomeWidgetAction.next,
      'previous' => HomeWidgetAction.previous,
      _ => null,
    };
  }
}
