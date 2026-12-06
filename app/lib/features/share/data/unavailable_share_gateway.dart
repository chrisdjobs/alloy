import 'package:alloy/core/failure.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/share/domain/share_gateway.dart';

/// [ShareGateway] for platforms that cannot share files.
///
/// Linux only offers save; the screen hides the share action through
/// [ShareGateway.supported].
final class UnavailableShareGateway implements ShareGateway {
  /// Creates the gateway.
  const new();

  @override
  bool get supported => false;

  @override
  Future<Result<void>> shareFiles(
    List<ShareFile> files, {
    String? text,
    String? subject,
    ShareOrigin? origin,
  }) async {
    return const Err(
      Failure.unknown(message: 'Sharing files is not supported here'),
    );
  }
}
