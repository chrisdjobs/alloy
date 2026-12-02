import 'package:alloy/features/library/domain/translation_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lyrics translation service; bootstrap overrides it with the cached one.
final translationServiceProvider = Provider<TranslationService>((ref) {
  throw UnimplementedError(
    'translationServiceProvider must be overridden during bootstrap',
  );
});
