import 'dart:typed_data';

import 'package:alloy/core/platform/user_file_saver.dart';
import 'package:alloy/features/profile_backup/domain/profile_file_gateway.dart';
import 'package:file_picker/file_picker.dart';

/// [ProfileFileGateway] backed by the native picker and a [UserFileSaver].
final class FilePickerProfileFileGateway implements ProfileFileGateway {
  /// Creates the gateway around [saver].
  const new({required this.saver});

  /// Writes the exported file where the listener can reach it.
  final UserFileSaver saver;

  @override
  Future<Uint8List?> pickProfileFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    return await file?.readAsBytes();
  }

  @override
  Future<String> saveProfileFile({
    required String name,
    required Uint8List bytes,
  }) {
    return saver.save(name: name, bytes: bytes, mimeType: 'application/json');
  }
}
