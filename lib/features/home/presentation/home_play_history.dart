import 'package:alloy/features/home/domain/home_sections.dart';
import 'package:alloy/features/library/domain/library_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'home_play_history.g.dart';

/// Play history of [period], reloaded whenever the player records a play.
///
/// The router passes the repository in, so this feature keeps importing only
/// the library's domain.
@riverpod
Stream<HomePlayHistory> homePlayHistory(
  Ref ref,
  LibraryRepository repository,
  HomePeriod period,
) async* {
  final window = _window(period, DateTime.now());
  yield await _read(repository, window);
  await for (final _ in repository.playHistoryChanges) {
    yield await _read(repository, window);
  }
}

/// First day of the window and the day after today, as query bounds.
({DateTime from, DateTime to}) _window(HomePeriod period, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final days = period == HomePeriod.week ? 7 : 30;
  return (
    from: today.subtract(Duration(days: days - 1)),
    to: today.add(const Duration(days: 1)),
  );
}

Future<HomePlayHistory> _read(
  LibraryRepository repository,
  ({DateTime from, DateTime to}) window,
) async {
  final counts = await repository.playCounts(window.from);
  final daily = await repository.dailyPlays(window.from, window.to);
  return HomePlayHistory(counts: counts, daily: daily);
}
