enum RecurrenceRule {
  none('Does not repeat'),
  daily('Daily'),
  weekdays('Weekdays'),
  weekly('Weekly'),
  monthly('Monthly'),
  customDays('Custom days');

  const RecurrenceRule(this.label);

  final String label;

  bool get isRepeating => this != RecurrenceRule.none;

  static RecurrenceRule fromName(String? value) {
    for (final rule in RecurrenceRule.values) {
      if (rule.name == value) {
        return rule;
      }
    }
    return RecurrenceRule.none;
  }

  static const Map<int, String> shortWeekdayNames = {
    DateTime.monday: 'Mon',
    DateTime.tuesday: 'Tue',
    DateTime.wednesday: 'Wed',
    DateTime.thursday: 'Thu',
    DateTime.friday: 'Fri',
    DateTime.saturday: 'Sat',
    DateTime.sunday: 'Sun',
  };

  static const Map<int, String> singleLetterWeekdays = {
    DateTime.monday: 'M',
    DateTime.tuesday: 'T',
    DateTime.wednesday: 'W',
    DateTime.thursday: 'T',
    DateTime.friday: 'F',
    DateTime.saturday: 'S',
    DateTime.sunday: 'S',
  };

  static List<int> normalizeWeekdays(Iterable<int> days) {
    final cleaned = days
        .where((day) => day >= DateTime.monday && day <= DateTime.sunday)
        .toSet()
        .toList()
      ..sort();
    return List.unmodifiable(cleaned);
  }

  static String formatSummary(RecurrenceRule rule, List<int> customWeekdays) {
    if (rule != RecurrenceRule.customDays) return rule.label;
    final normalized = normalizeWeekdays(customWeekdays);
    if (normalized.isEmpty) return rule.label;
    if (normalized.length == 7) return 'Daily';
    if (normalized.length == 5 &&
        normalized.every((d) => d >= DateTime.monday && d <= DateTime.friday)) {
      return 'Weekdays';
    }
    return normalized.map((d) => shortWeekdayNames[d]!).join(', ');
  }
}
