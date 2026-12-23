import 'package:alloy/features/downloader/domain/download_models.dart';

/// Checks the first bytes of a download to tell a playable audio stream from
/// an error page or another format.
abstract final class AudioValidator {
  /// `fLaC`, the marker every native FLAC stream starts with.
  static const List<int> _flacMagic = [0x66, 0x4C, 0x61, 0x43];

  /// `OggS`, the capture pattern of every Ogg page (Vorbis and Opus).
  static const List<int> _oggMagic = [0x4F, 0x67, 0x67, 0x53];

  /// `ftyp`, the box type that opens an MPEG-4 file after its size.
  static const List<int> _ftyp = [0x66, 0x74, 0x79, 0x70];

  /// `ID3`, the header of an MP3 with an ID3v2 tag.
  static const List<int> _id3 = [0x49, 0x44, 0x33];

  /// Whether [bytes] start with the container header of [format].
  static bool hasMagic(DownloadAudioFormat format, List<int> bytes) {
    return switch (format) {
      DownloadAudioFormat.flac => _startsWith(bytes, 0, _flacMagic),
      DownloadAudioFormat.m4a => _startsWith(bytes, 4, _ftyp),
      DownloadAudioFormat.ogg ||
      DownloadAudioFormat.opus => _startsWith(bytes, 0, _oggMagic),
      DownloadAudioFormat.mp3_320 =>
        _startsWith(bytes, 0, _id3) || _looksLikeMpegFrame(bytes),
    };
  }

  /// Whether [bytes] look like an HTML or XML document.
  ///
  /// Servers often answer a dead link with an error page and status 200, so
  /// the downloader reports that case with its own message.
  static bool looksLikeMarkup(List<int> bytes) {
    final head = String.fromCharCodes(bytes.take(64)).trimLeft().toLowerCase();
    return head.startsWith('<!doctype html') ||
        head.startsWith('<html') ||
        head.startsWith('<?xml');
  }

  static bool _looksLikeMpegFrame(List<int> bytes) {
    if (bytes.length < 2) return false;
    // Eleven sync bits followed by a layer other than the reserved value.
    return bytes[0] == 0xFF &&
        (bytes[1] & 0xE0) == 0xE0 &&
        (bytes[1] & 0x06) != 0;
  }

  static bool _startsWith(List<int> bytes, int offset, List<int> magic) {
    if (bytes.length < offset + magic.length) return false;
    for (var i = 0; i < magic.length; i++) {
      if (bytes[offset + i] != magic[i]) return false;
    }
    return true;
  }
}
