enum RecurrenceRule {
  none('Does not repeat'),
  daily('Daily'),
  weekly('Weekly'),
  monthly('Monthly');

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
}
