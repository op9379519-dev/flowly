import '../utils/date_utils.dart';

/// Pure-Dart scheduling and recurrence calculator for reminders, meetings,
/// subscriptions, and lead follow-ups (100% unit-testable without platform APIs).
class AlarmScheduler {
  AlarmScheduler._();

  /// Computes the next occurrence strictly after [after] (or [base] itself if in future).
  static DateTime? nextReminderOccurrence({
    required DateTime base,
    required String repeatRule,
    int repeatInterval = 1,
    DateTime? snoozedUntil,
    required DateTime now,
  }) {
    final safeInterval = repeatInterval < 1 ? 1 : repeatInterval;

    if (snoozedUntil != null && snoozedUntil.isAfter(now)) {
      return snoozedUntil;
    }

    if (repeatRule == 'none') {
      return base.isAfter(now) ? base : null;
    }

    var candidate = base;
    // Guard against infinite loops on corrupt ancient timestamps.
    var guard = 0;
    while (!candidate.isAfter(now) && guard < 10000) {
      candidate = advanceByRule(
        base: base,
        current: candidate,
        repeatRule: repeatRule,
        interval: safeInterval,
      );
      guard++;
    }
    return candidate.isAfter(now) ? candidate : null;
  }

  /// Advances [current] by one recurrence step while preserving the original
  /// day-of-month intent (e.g., Jan 31 -> Feb 28/29 -> Mar 31).
  static DateTime advanceByRule({
    required DateTime base,
    required DateTime current,
    required String repeatRule,
    int interval = 1,
  }) {
    final step = interval < 1 ? 1 : interval;
    switch (repeatRule) {
      case 'daily':
        return DateTime(
          current.year,
          current.month,
          current.day + step,
          base.hour,
          base.minute,
          base.second,
        );
      case 'weekly':
        return DateTime(
          current.year,
          current.month,
          current.day + (7 * step),
          base.hour,
          base.minute,
          base.second,
        );
      case 'monthly':
        final totalMonths = current.year * 12 + (current.month - 1) + step;
        final targetYear = totalMonths ~/ 12;
        final targetMonth = (totalMonths % 12) + 1;
        final maxDay = FlowlyDateUtils.daysInMonth(targetYear, targetMonth);
        final targetDay = base.day > maxDay ? maxDay : base.day;
        return DateTime(
          targetYear,
          targetMonth,
          targetDay,
          base.hour,
          base.minute,
          base.second,
        );
      case 'yearly':
        final targetYear = current.year + step;
        final maxDay = FlowlyDateUtils.daysInMonth(targetYear, base.month);
        final targetDay = base.day > maxDay ? maxDay : base.day;
        return DateTime(
          targetYear,
          base.month,
          targetDay,
          base.hour,
          base.minute,
          base.second,
        );
      default:
        return current;
    }
  }

  /// Returns snooze target timestamp from [now].
  static DateTime snoozeTarget({
    required Duration delay,
    required DateTime now,
  }) {
    return now.add(delay);
  }

  /// Returns tomorrow at 9:00 AM local time.
  static DateTime tomorrowMorning(DateTime now) =>
      DateTime(now.year, now.month, now.day + 1, 9, 0);

  /// Early alert timestamp for a meeting.
  static DateTime? meetingAlertTime({
    required DateTime startsAt,
    required int earlyAlertMinutes,
    required DateTime now,
  }) {
    if (earlyAlertMinutes < 0) return null;
    final alert = startsAt.subtract(Duration(minutes: earlyAlertMinutes));
    return alert.isAfter(now) ? alert : null;
  }

  /// Returns (slot, alertDateTime) pairs for subscription renewal notifications:
  /// slot 0 = alertDaysBefore (9 AM), slot 1 = 1 day before (9 AM), slot 2 = day-of (9 AM).
  static List<(int slot, DateTime when)> subscriptionAlertTimes({
    required DateTime renewalDate,
    required int alertDaysBefore,
    required DateTime now,
  }) {
    final results = <(int, DateTime)>[];
    final seenDates = <String>{};
    final offsets = <int>[
      if (alertDaysBefore > 1) alertDaysBefore,
      1,
      0,
    ];
    for (var i = 0; i < offsets.length; i++) {
      final d = renewalDate.subtract(Duration(days: offsets[i]));
      final scheduled = DateTime(d.year, d.month, d.day, 9, 0);
      final key = FlowlyDateUtils.dateKey(scheduled);
      if (scheduled.isAfter(now) && seenDates.add(key)) {
        results.add((i, scheduled));
      }
    }
    return results;
  }
}
