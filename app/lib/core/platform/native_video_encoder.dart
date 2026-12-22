import 'package:flutter/services.dart';

/// MP4 encoding backed by the host.
///
/// One session encodes a card into an H.264/AAC MP4. The host converts and
/// encodes off its platform thread, and the caller awaits every frame, so only
/// one uncompressed frame is in flight at a time.
abstract interface class NativeVideoEncoder {
  /// Whether the host can encode an MP4.
  bool get supported;

  /// Starts a session that writes the MP4 at [path].
  ///
  /// [pcm] is little-endian 16-bit PCM at [sampleRate] and [audioChannels]
  /// covering the whole video; it becomes the AAC track. Returns false when
  /// the host cannot start the encoders.
  Future<bool> start({
    required String path,
    required int width,
    required int height,
    required int fps,
    required int videoBitrate,
    required int audioBitrate,
    required int sampleRate,
    required int audioChannels,
    required Uint8List pcm,
  });

  /// Appends [rgba] (width times height times 4) as [repeatCount] consecutive
  /// frames of the video.
  ///
  /// Sending the same frame instance for a still card lets the host convert
  /// it once instead of paying the color conversion for every frame.
  Future<bool> appendFrame({required Uint8List rgba, required int repeatCount});

  /// Ends the stream and finalizes the file; false when the encode failed.
  Future<bool> finish();

  /// Stops the active session and frees its codecs; never fails.
  Future<void> cancel();
}

/// [NativeVideoEncoder] that always reports it cannot encode.
final class UnsupportedNativeVideoEncoder implements NativeVideoEncoder {
  /// Creates the unsupported encoder.
  const new();

  @override
  bool get supported => false;

  @override
  Future<bool> start({
    required String path,
    required int width,
    required int height,
    required int fps,
    required int videoBitrate,
    required int audioBitrate,
    required int sampleRate,
    required int audioChannels,
    required Uint8List pcm,
  }) async => false;

  @override
  Future<bool> appendFrame({
    required Uint8List rgba,
    required int repeatCount,
  }) async => false;

  @override
  Future<bool> finish() async => false;

  @override
  Future<void> cancel() async {}
}

/// [NativeVideoEncoder] backed by the
/// `com.dynamjobs.alloy/video_encoder` channel.
final class MethodChannelNativeVideoEncoder implements NativeVideoEncoder {
  /// Creates the channel-backed encoder.
  const new();

  static const _channel = MethodChannel('com.dynamjobs.alloy/video_encoder');

  @override
  bool get supported => true;

  @override
  Future<bool> start({
    required String path,
    required int width,
    required int height,
    required int fps,
    required int videoBitrate,
    required int audioBitrate,
    required int sampleRate,
    required int audioChannels,
    required Uint8List pcm,
  }) async {
    try {
      await _channel.invokeMethod<void>('start', {
        'path': path,
        'width': width,
        'height': height,
        'fps': fps,
        'videoBitrate': videoBitrate,
        'audioBitrate': audioBitrate,
        'sampleRate': sampleRate,
        'audioChannels': audioChannels,
        'pcm': pcm,
      });
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> appendFrame({
    required Uint8List rgba,
    required int repeatCount,
  }) async {
    try {
      await _channel.invokeMethod<void>('appendFrame', {
        'rgba': rgba,
        'repeatCount': repeatCount,
      });
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> finish() async {
    try {
      await _channel.invokeMethod<void>('finish');
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancel');
    } on PlatformException {
      // The session already ended; nothing left to stop.
    } on MissingPluginException {
      // The host has no video encoder channel.
    }
  }
}
