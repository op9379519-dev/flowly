import '../../../core/utils/date_utils.dart';

class StreakStats {
  const StreakStats({required this.current, required this.best});

  final int current;
  final int best;
}

class StreakCalculator {
  StreakCalculator._();

  /// Computes current active streak (counting today or yesterday) and all-time best streak.
  static StreakStats compute(Set<String> completedDateKeys, {DateTime? now}) {
    if (completedDateKeys.isEmpty) {
      return const StreakStats(current: 0, best: 0);
    }
    final ref = FlowlyDateUtils.startOfDay(now ?? DateTime.now());
    final todayKey = FlowlyDateUtils.dateKey(ref);
    final yesterdayKey = FlowlyDateUtils.dateKey(
      ref.subtract(const Duration(days: 1)),
    );

    var current = 0;
    DateTime? cursor;
    if (completedDateKeys.contains(todayKey)) {
      cursor = ref;
    } else if (completedDateKeys.contains(yesterdayKey)) {
      cursor = ref.subtract(const Duration(days: 1));
    }
    while (cursor != null &&
        completedDateKeys.contains(FlowlyDateUtils.dateKey(cursor))) {
      current++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final sortedDates = completedDateKeys
        .map(FlowlyDateUtils.parseDateKey)
        .toList()
      ..sort();
    var best = 1;
    var run = 1;
    for (var i = 1; i < sortedDates.length; i++) {
      final diff = sortedDates[i].difference(sortedDates[i - 1]).inDays;
      if (diff == 1) {
        run++;
        if (run > best) best = run;
      } else if (diff > 1) {
        run = 1;
      }
    }
    if (current > best) best = current;
    return StreakStats(current: current, best: best);
  }
}
