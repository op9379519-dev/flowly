import 'package:flowly/core/notifications/alarm_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AlarmScheduler', () {
    final now = DateTime(2026, 12, 25, 10, 0);

    test('one-time future reminder returns base time', () {
      final base = DateTime(2026, 12, 25, 14, 30);
      final next = AlarmScheduler.nextReminderOccurrence(
        base: base,
        repeatRule: 'none',
        now: now,
      );
      expect(next, base);
    });

    test('one-time past reminder returns null', () {
      final base = DateTime(2026, 12, 25, 9, 0);
      final next = AlarmScheduler.nextReminderOccurrence(
        base: base,
        repeatRule: 'none',
        now: now,
      );
      expect(next, isNull);
    });

    test('snoozedUntil overrides past base time when in future', () {
      final snoozed = now.add(const Duration(minutes: 10));
      final next = AlarmScheduler.nextReminderOccurrence(
        base: now.subtract(const Duration(hours: 1)),
        repeatRule: 'none',
        snoozedUntil: snoozed,
        now: now,
      );
      expect(next, snoozed);
    });

    test('daily repeat advances past now preserving time', () {
      final base = DateTime(2026, 12, 20, 8, 30);
      final next = AlarmScheduler.nextReminderOccurrence(
        base: base,
        repeatRule: 'daily',
        now: now,
      );
      expect(next, DateTime(2026, 12, 26, 8, 30));
    });

    test('daily repeat with interval 2 advances in 2-day steps', () {
      final base = DateTime(2026, 12, 24, 15, 0);
      final next = AlarmScheduler.nextReminderOccurrence(
        base: base,
        repeatRule: 'daily',
        repeatInterval: 2,
        now: now,
      );
      expect(next, DateTime(2026, 12, 26, 15, 0));
    });

    test('weekly repeat advances by 7 days', () {
      final base = DateTime(2026, 12, 18, 11, 0);
      final next = AlarmScheduler.nextReminderOccurrence(
        base: base,
        repeatRule: 'weekly',
        now: now,
      );
      expect(next, DateTime(2026, 12, 25, 11, 0));
    });

    test('monthly repeat clamps Jan 31 to Feb 28 (non-leap) and recovers Mar 31', () {
      final base = DateTime(2026, 1, 31, 9, 0);
      final feb = AlarmScheduler.advanceByRule(
        base: base,
        current: base,
        repeatRule: 'monthly',
      );
      expect(feb, DateTime(2026, 2, 28, 9, 0));
      final mar = AlarmScheduler.advanceByRule(
        base: base,
        current: feb,
        repeatRule: 'monthly',
      );
      expect(mar, DateTime(2026, 3, 31, 9, 0));
    });

    test('monthly repeat clamps Jan 31 to Feb 29 on leap year 2028', () {
      final base = DateTime(2028, 1, 31, 9, 0);
      final feb = AlarmScheduler.advanceByRule(
        base: base,
        current: base,
        repeatRule: 'monthly',
      );
      expect(feb, DateTime(2028, 2, 29, 9, 0));
    });

    test('yearly repeat clamps Feb 29 to Feb 28 on non-leap year', () {
      final base = DateTime(2024, 2, 29, 10, 0);
      final next = AlarmScheduler.advanceByRule(
        base: base,
        current: base,
        repeatRule: 'yearly',
      );
      expect(next, DateTime(2025, 2, 28, 10, 0));
    });

    test('snoozeTarget and tomorrowMorning return expected timestamps', () {
      expect(
        AlarmScheduler.snoozeTarget(delay: const Duration(minutes: 30), now: now),
        DateTime(2026, 12, 25, 10, 30),
      );
      expect(
        AlarmScheduler.tomorrowMorning(now),
        DateTime(2026, 12, 26, 9, 0),
      );
    });

    test('meetingAlertTime subtracts early alert minutes', () {
      final start = DateTime(2026, 12, 25, 15, 0);
      expect(
        AlarmScheduler.meetingAlertTime(
          startsAt: start,
          earlyAlertMinutes: 15,
          now: now,
        ),
        DateTime(2026, 12, 25, 14, 45),
      );
      expect(
        AlarmScheduler.meetingAlertTime(
          startsAt: now.add(const Duration(minutes: 5)),
          earlyAlertMinutes: 15,
          now: now,
        ),
        isNull,
      );
    });

    test('subscriptionAlertTimes generates alertDays, 1d, and day-of slots', () {
      final renewal = DateTime(2027, 1, 10);
      final slots = AlarmScheduler.subscriptionAlertTimes(
        renewalDate: renewal,
        alertDaysBefore: 7,
        now: now,
      );
      expect(slots.length, 3);
      expect(slots[0].$2, DateTime(2027, 1, 3, 9, 0));
      expect(slots[1].$2, DateTime(2027, 1, 9, 9, 0));
      expect(slots[2].$2, DateTime(2027, 1, 10, 9, 0));
    });
  });
}
