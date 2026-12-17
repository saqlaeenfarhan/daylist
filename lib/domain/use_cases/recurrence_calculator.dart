import '../models/recurrence_rule.dart';

class RecurrenceCalculator {
  const RecurrenceCalculator._();

  /// Computes the next occurrence strictly from the original scheduled date.
  ///
  /// Handles month-end clamping safely (e.g., Jan 31 + 1 month -> Feb 28/29).
  static DateTime nextOccurrence(DateTime originalDate, RecurrenceRule rule) {
    final base = DateTime(originalDate.year, originalDate.month, originalDate.day);
    return switch (rule) {
      RecurrenceRule.none => base,
      RecurrenceRule.daily => base.add(const Duration(days: 1)),
      RecurrenceRule.weekly => base.add(const Duration(days: 7)),
      RecurrenceRule.monthly => _addOneMonth(base),
    };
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
