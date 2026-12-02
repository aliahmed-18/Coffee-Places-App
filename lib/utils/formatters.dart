import 'dart:math';

/// Small helpers for formatting money, dates and times
/// (written by hand so we don't need the `intl` package).
class Fmt {
  static const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  static const monthsLong = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];
  static const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const weekdaysLong = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];

  /// Bahraini Dinar uses 3 decimal places (fils).
  static String bhd(double v) => 'BHD ${v.toStringAsFixed(3)}';
  static String bhdShort(double v) =>
      v >= 1000 ? 'BHD ${(v / 1000).toStringAsFixed(1)}k' : 'BHD ${v.toStringAsFixed(v >= 100 ? 0 : 2)}';

  static String date(DateTime d) => '${d.day} ${months[d.month - 1]} ${d.year}';
  static String dayMonth(DateTime d) => '${d.day} ${months[d.month - 1]}';
  static String weekdayDate(DateTime d) =>
      '${weekdays[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
  static String monthYear(DateTime d) => '${monthsLong[d.month - 1]} ${d.year}';

  /// Hour (0-23, may be fractional e.g. 7.5) to "7:30 AM".
  static String hour(double h) {
    final hh = h.floor() % 24;
    final mm = ((h - h.floor()) * 60).round();
    final suffix = hh >= 12 ? 'PM' : 'AM';
    final h12 = hh % 12 == 0 ? 12 : hh % 12;
    return '$h12:${mm.toString().padLeft(2, '0')} $suffix';
  }

  static String time(DateTime d) => hour(d.hour + d.minute / 60);

  static String hoursRange(double open, double close) =>
      '${hour(open)} – ${hour(close)}';

  static String relative(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 30) return '${diff.inDays}d ago';
    return date(d);
  }
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime startOfWeek(DateTime d) =>
    dateOnly(d).subtract(Duration(days: d.weekday - 1));

final _rand = Random();

/// Unique-enough id for local records.
String newId([String prefix = 'id']) =>
    '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_rand.nextInt(99999)}';
