class TaskList {
  const TaskList({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.iconKey,
  });

  static const String inboxId = 'inbox';

  final String id;
  final String name;
  final int colorValue;
  final String iconKey;

  TaskList copyWith({
    String? id,
    String? name,
    int? colorValue,
    String? iconKey,
  }) {
    return TaskList(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      iconKey: iconKey ?? this.iconKey,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'colorValue': colorValue,
      'iconKey': iconKey,
    };
  }

  factory TaskList.fromJson(Map<String, dynamic> json) {
    return TaskList(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Untitled',
      colorValue: json['colorValue'] as int? ?? 0xFF3B82F6,
      iconKey: json['iconKey'] as String? ?? 'list',
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TaskList &&
        other.id == id &&
        other.name == name &&
        other.colorValue == colorValue &&
        other.iconKey == iconKey;
  }

  @override
  int get hashCode => Object.hash(id, name, colorValue, iconKey);
}
