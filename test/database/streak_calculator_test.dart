import 'package:flowly/features/habits/domain/streak_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 25);

  test('empty logs produce zero streaks', () {
    final s = StreakCalculator.compute({}, now: today);
    expect(s.current, 0);
    expect(s.best, 0);
  });

  test('consecutive days ending today count current and best', () {
    final s = StreakCalculator.compute({
      '2026-12-23',
      '2026-12-24',
      '2026-12-25',
    }, now: today);
    expect(s.current, 3);
    expect(s.best, 3);
  });

  test('streak ending yesterday remains active', () {
    final s = StreakCalculator.compute({
      '2026-12-22',
      '2026-12-23',
      '2026-12-24',
    }, now: today);
    expect(s.current, 3);
    expect(s.best, 3);
  });

  test('gap before yesterday resets current but preserves best', () {
    final s = StreakCalculator.compute({
      '2026-12-01',
      '2026-12-02',
      '2026-12-03',
      '2026-12-04',
      '2026-12-05',
      '2026-12-23',
    }, now: today);
    expect(s.current, 0);
    expect(s.best, 5);
  });
}
