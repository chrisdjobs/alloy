import 'package:alloy/core/result.dart';

/// Translates the text of lyric lines into another language.
///
/// Implementations must never touch LRC timestamps: only the text of each line
/// is translated. The player talks to this interface, so the provider behind it
/// (Google Translate today) can be swapped in bootstrap without changing the
/// player.
abstract interface class TranslationService {
  /// Translates [lines] into [targetLanguage], a language code such as `es`.
  ///
  /// Returns one entry per input line, in the same order. An entry is `null`
  /// when that line could not be translated. A failed [Result] means the whole
  /// request could not be made right now (rate limited, cooling down after a
  /// failure, or the network is down), so the caller can offer a retry.
  Future<Result<List<String?>>> translateLines({
    required String trackId,
    required List<String> lines,
    required String targetLanguage,
  });
}
