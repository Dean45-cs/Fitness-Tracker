/// Helpers for working with "day keys": the epoch-ms of local midnight.
///
/// Diary entries and body metrics are bucketed per calendar day, so we store a
/// single normalized integer instead of a full timestamp.
class Day {
  const Day._();

  /// Epoch-ms of local midnight for [date].
  static int keyOf(DateTime date) =>
      DateTime(date.year, date.month, date.day).millisecondsSinceEpoch;

  /// The day key for today.
  static int todayKey() => keyOf(DateTime.now());

  /// Converts a day key back into a [DateTime] at local midnight.
  static DateTime toDate(int key) => DateTime.fromMillisecondsSinceEpoch(key);

  /// Day key shifted by [days] relative to today (negative = past).
  static int relative(int days) =>
      keyOf(DateTime.now().add(Duration(days: days)));
}
