import 'package:intl/intl.dart';

/// Formats [bytes] as a compact size such as "2.7 GB" or "13 MB".
///
/// Binary units keep the figures in line with the sizes music players report;
/// [locale] localizes the decimal separator.
String formatBytes(int bytes, {String? locale}) {
  if (bytes <= 0) return '0 MB';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  final pattern = unit == 0 || value >= 100 ? '#,##0' : '#,##0.#';
  final formatted = NumberFormat(pattern, locale).format(value);
  return '$formatted ${units[unit]}';
}
