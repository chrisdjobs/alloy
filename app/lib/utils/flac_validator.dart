/// Checks the first bytes of a download to tell a FLAC stream from an error
/// page or another format.
abstract final class FlacValidator {
  /// The four bytes every native FLAC stream starts with: `fLaC`.
  static const List<int> magic = [0x66, 0x4C, 0x61, 0x43];

  /// Whether [bytes] start with the `fLaC` marker.
  static bool hasFlacMagic(List<int> bytes) {
    if (bytes.length < magic.length) return false;
    for (var i = 0; i < magic.length; i++) {
      if (bytes[i] != magic[i]) return false;
    }
    return true;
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
}
