import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'search_notifier.g.dart';

/// Queries typed in the library search, newest first.
///
/// Kept for the session only: the search screen shows them as suggestions
/// when the field is empty, so a listener can repeat a search with one tap.
@Riverpod(keepAlive: true)
class SearchHistoryNotifier extends _$SearchHistoryNotifier {
  /// Number of recent queries kept.
  static const int _maxEntries = 10;

  @override
  List<String> build() => const [];

  /// Records [query] as the newest search, dropping a previous equal entry.
  void add(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final needle = trimmed.toLowerCase();
    state = [
      trimmed,
      for (final entry in state)
        if (entry.toLowerCase() != needle) entry,
    ].take(_maxEntries).toList(growable: false);
  }

  /// Forgets [query].
  void remove(String query) {
    state = [
      for (final entry in state)
        if (entry != query) entry,
    ];
  }

  /// Forgets every recent query.
  void clear() => state = const [];
}
