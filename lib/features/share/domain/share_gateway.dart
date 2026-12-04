import 'dart:typed_data';

import 'package:alloy/core/result.dart';

/// One file handed to the platform share sheet.
final class ShareFile {
  /// Creates a file from its encoded [bytes].
  const new({required this.name, required this.bytes, required this.mimeType});

  /// File name shown by the receiving app.
  final String name;

  /// Encoded contents.
  final Uint8List bytes;

  /// MIME type of [bytes].
  final String mimeType;
}

/// Rectangle the share sheet points at on iPad-like platforms.
typedef ShareOrigin = ({double left, double top, double width, double height});

/// Opens the platform share sheet with the prepared files.
abstract interface class ShareGateway {
  /// Whether the platform can share files through a share sheet.
  bool get supported;

  /// Shares [files] together, with an optional [text] and [subject].
  ///
  /// [origin] is ignored where the platform anchors the sheet itself.
  Future<Result<void>> shareFiles(
    List<ShareFile> files, {
    String? text,
    String? subject,
    ShareOrigin? origin,
  });
}
