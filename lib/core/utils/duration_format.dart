/// Formats [duration] as "m:ss", or "h:mm:ss" once it reaches an hour.
///
/// A missing duration renders as the placeholder "--:--" instead of failing:
/// sources are allowed to report tracks without a length.
String formatTrackDuration(Duration? duration) {
  if (duration == null) return '--:--';
  final seconds = duration.inSeconds;
  final minutes = seconds ~/ 60;
  final remainder = (seconds % 60).toString().padLeft(2, '0');
  final hours = minutes ~/ 60;
  if (hours == 0) return '$minutes:$remainder';
  return '$hours:${(minutes % 60).toString().padLeft(2, '0')}:$remainder';
}

/// Formats a total length as "27h 19min", or "45min" below an hour.
///
/// Used for summaries such as the queue header, where the exact seconds do not
/// matter and the hours keep the line short.
String formatTotalDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  if (hours == 0) return '${duration.inMinutes}min';
  if (minutes == 0) return '${hours}h';
  return '${hours}h ${minutes}min';
}
