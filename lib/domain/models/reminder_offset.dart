enum ReminderOffset {
  none(null, 'No reminder'),
  atTime(0, 'At due time'),
  tenMinutes(10, '10 min before'),
  thirtyMinutes(30, '30 min before'),
  oneHour(60, '1 hour before');

  const ReminderOffset(this.minutesBefore, this.label);

  final int? minutesBefore;
  final String label;

  bool get isEnabled => minutesBefore != null;

  static ReminderOffset fromName(String? value) {
    for (final offset in ReminderOffset.values) {
      if (offset.name == value) {
        return offset;
      }
    }
    return ReminderOffset.none;
  }
}
