import 'package:intl/intl.dart';

class FlowlyDateUtils {
  FlowlyDateUtils._();

  static DateTime startOfDay(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static DateTime endOfDay(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day, 23, 59, 59, 999);

  static DateTime startOfMonth(DateTime dt) => DateTime(dt.year, dt.month, 1);

  static DateTime endOfMonth(DateTime dt) =>
      DateTime(dt.year, dt.month + 1, 0, 23, 59, 59, 999);

  static String monthKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}';

  static String dateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  static DateTime parseDateKey(String key) {
    final parts = key.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String friendlyDate(DateTime dt, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    if (isSameDay(dt, ref)) return 'Today';
    if (isSameDay(dt, ref.add(const Duration(days: 1)))) return 'Tomorrow';
    if (isSameDay(dt, ref.subtract(const Duration(days: 1)))) {
      return 'Yesterday';
    }
    if (dt.year == ref.year) {
      return DateFormat('EEE, d MMM').format(dt);
    }
    return DateFormat('d MMM yyyy').format(dt);
  }

  static String friendlyDateTime(DateTime dt, {DateTime? now}) =>
      '${friendlyDate(dt, now: now)} • ${DateFormat('h:mm a').format(dt)}';

  static String formatTime(DateTime dt) => DateFormat('h:mm a').format(dt);

  static String formatMonthLabel(DateTime dt) =>
      DateFormat('MMMM yyyy').format(dt);

  static String formatShortMonth(DateTime dt) => DateFormat('MMM').format(dt);

  static String formatDuration(int totalSeconds) {
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    if (h > 0) {
      return '${h}h ${m.toString().padLeft(2, '0')}m';
    }
    return '${m}m ${s.toString().padLeft(2, '0')}s';
  }

  static String formatTimerClock(int totalSeconds) {
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  static String greetingForHour(int hour) {
    if (hour < 5) return 'Late night flow';
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    if (hour < 21) return 'Good evening';
    return 'Winding down';
  }

  static int daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;
}
