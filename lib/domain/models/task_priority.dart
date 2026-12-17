enum TaskPriority {
  none(0, 'None'),
  low(1, 'Low'),
  medium(2, 'Medium'),
  high(3, 'High');

  const TaskPriority(this.weight, this.label);

  final int weight;
  final String label;

  static TaskPriority fromName(String? value) {
    for (final priority in TaskPriority.values) {
      if (priority.name == value) {
        return priority;
      }
    }
    return TaskPriority.none;
  }
}
