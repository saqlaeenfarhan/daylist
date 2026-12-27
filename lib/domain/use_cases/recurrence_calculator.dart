import '../models/recurrence_rule.dart';

class RecurrenceCalculator {
  const RecurrenceCalculator._();

  /// Computes the next occurrence strictly from the original scheduled date.
  ///
  /// Handles weekdays (Mon-Fri), custom weekday sets (ISO 1..7), and
  /// month-end clamping safely (e.g., Jan 31 + 1 month -> Feb 28/29).
  static DateTime nextOccurrence(
    DateTime originalDate,
    RecurrenceRule rule, {
    List<int> customWeekdays = const [],
  }) {
    final base =
        DateTime(originalDate.year, originalDate.month, originalDate.day);
    return switch (rule) {
      RecurrenceRule.none => base,
      RecurrenceRule.daily => base.add(const Duration(days: 1)),
      RecurrenceRule.weekdays => _nextWeekday(base),
      RecurrenceRule.weekly => base.add(const Duration(days: 7)),
      RecurrenceRule.monthly => _addOneMonth(base),
      RecurrenceRule.customDays => _nextCustomWeekday(base, customWeekdays),
    };
  }

  static DateTime _nextWeekday(DateTime date) {
    var candidate = date.add(const Duration(days: 1));
    while (candidate.weekday == DateTime.saturday ||
        candidate.weekday == DateTime.sunday) {
      candidate = candidate.add(const Duration(days: 1));
    }
    return candidate;
  }

  static DateTime _nextCustomWeekday(DateTime date, List<int> customWeekdays) {
    final normalized = RecurrenceRule.normalizeWeekdays(customWeekdays);
    if (normalized.isEmpty) {
      return date.add(const Duration(days: 1));
    }
    for (var offset = 1; offset <= 7; offset++) {
      final candidate = date.add(Duration(days: offset));
      if (normalized.contains(candidate.weekday)) {
        return candidate;
      }
    }
    return date.add(const Duration(days: 7));
  }

  static DateTime _addOneMonth(DateTime date) {
    final targetYear = date.month == 12 ? date.year + 1 : date.year;
    final targetMonth = date.month == 12 ? 1 : date.month + 1;
    final lastDayOfTargetMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final clampedDay =
        date.day > lastDayOfTargetMonth ? lastDayOfTargetMonth : date.day;
    return DateTime(targetYear, targetMonth, clampedDay);
  }
}
