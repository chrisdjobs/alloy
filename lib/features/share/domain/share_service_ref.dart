import 'package:alloy/features/share/domain/share_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Share service; bootstrap overrides it with the platform wiring.
final shareServiceProvider = Provider<ShareService>((ref) {
  throw UnimplementedError(
    'shareServiceProvider must be overridden during bootstrap',
  );
});
