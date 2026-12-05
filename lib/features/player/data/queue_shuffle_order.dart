import 'dart:math';

import 'package:just_audio/just_audio.dart';

/// Shuffle order that lets the app decide where an inserted track lands.
///
/// just_audio's default order inserts every new source at a random position of
/// the shuffled queue. The queue sheet paints that order and the track menu
/// promises "play next" and "add to queue", so [insertAt] selects the position
/// for the next insertion instead. Every other operation keeps the default
/// behaviour: a load or a shuffle scatters the whole queue.
final class QueueShuffleOrder extends ShuffleOrder {
  /// Creates an empty order.
  new({Random? random}) : _random = random ?? Random();

  final Random _random;
  final List<int> _indices = [];

  /// Position, in playing order, the next inserted indices take.
  ///
  /// Null keeps the random placement just_audio expects for a load or a move.
  /// [insert] consumes it, so one insertion can never affect the next one.
  int? insertAt;

  @override
  List<int> get indices => List.unmodifiable(_indices);

  @override
  void shuffle({int? initialIndex}) {
    if (_indices.length <= 1) return;
    _indices.shuffle(_random);
    if (initialIndex == null) return;
    // The track that is sounding leads the new order, so the first row of the
    // queue sheet is the one the listener hears.
    final position = _indices.indexOf(initialIndex);
    if (position <= 0) return;
    final first = _indices[0];
    _indices[0] = initialIndex;
    _indices[position] = first;
  }

  @override
  void insert(int index, int count) {
    // Sequence indices from [index] on move down one row each.
    for (var i = 0; i < _indices.length; i++) {
      if (_indices[i] >= index) _indices[i] += count;
    }
    final added = List.generate(count, (i) => index + i);
    final at = insertAt;
    insertAt = null;
    if (at == null) {
      for (final item in added) {
        _indices.insert(_random.nextInt(_indices.length + 1), item);
      }
      return;
    }
    final position = at < 0 ? 0 : (at > _indices.length ? _indices.length : at);
    _indices.insertAll(position, added);
  }

  @override
  void removeRange(int start, int end) {
    final count = end - start;
    _indices.removeWhere((index) => index >= start && index < end);
    for (var i = 0; i < _indices.length; i++) {
      if (_indices[i] >= end) _indices[i] -= count;
    }
  }

  @override
  void clear() {
    _indices.clear();
    insertAt = null;
  }
}
