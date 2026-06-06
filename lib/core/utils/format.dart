import 'package:intl/intl.dart';

const _weekdays = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

String fmtKcal(num v) => '${v.round()} kcal';

String fmtKg(num v) => '${v.toStringAsFixed(1)} kg';

String fmtGrams(num v) => '${v.round()} g';

String fmtDistance(double meters) {
  if (meters >= 1000) return '${(meters / 1000).toStringAsFixed(2)} km';
  return '${meters.round()} m';
}

String fmtPace(double meters, int seconds) {
  if (meters <= 0 || seconds <= 0) return '–';
  final secPerKm = seconds / (meters / 1000);
  final m = secPerKm ~/ 60;
  final s = (secPerKm % 60).round();
  return '$m:${s.toString().padLeft(2, '0')} /km';
}

String fmtDuration(int seconds) {
  final d = Duration(seconds: seconds);
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = d.inSeconds % 60;
  if (h > 0) return '${h}h ${m}min';
  if (m > 0) return '${m}min ${s}s';
  return '${s}s';
}

String fmtDate(DateTime d) => DateFormat('dd.MM.yyyy').format(d);

String fmtDayLabel(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${DateFormat('dd.MM.').format(d)}';

String fmtShortDate(DateTime d) => DateFormat('dd.MM.').format(d);
