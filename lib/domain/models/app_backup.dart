import 'dart:convert';

import 'task_list.dart';
import 'todo_task.dart';

class AppBackup {
  const AppBackup({
    required this.version,
    required this.exportedAt,
    required this.lists,
    required this.tasks,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? exportedAt;

  static const int currentVersion = 2;

  final int version;
  final DateTime exportedAt;
  final DateTime updatedAt;
  final List<TaskList> lists;
  final List<TodoTask> tasks;

  String toPrettyJson() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert({
      'app': 'Daylist',
      'version': version,
      'exportedAt': exportedAt.toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
      'lists': lists.map((list) => list.toJson()).toList(),
      'tasks': tasks.map((task) => task.toJson()).toList(),
    });
  }

  factory AppBackup.fromJsonString(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup root must be a JSON object.');
    }

    final rawLists = decoded['lists'];
    final rawTasks = decoded['tasks'];
    if (rawLists is! List || rawTasks is! List) {
      throw const FormatException(
        'Backup must contain valid "lists" and "tasks" arrays.',
      );
    }

    final lists = rawLists
        .whereType<Map<String, dynamic>>()
        .map(TaskList.fromJson)
        .where((list) => list.id.isNotEmpty && list.id != TaskList.inboxId)
        .toList();

    final validListIds = {
      TaskList.inboxId,
      ...lists.map((list) => list.id),
    };

    final tasks = rawTasks
        .whereType<Map<String, dynamic>>()
        .map(TodoTask.fromJson)
        .where((task) => task.id.isNotEmpty && task.title.trim().isNotEmpty)
        .map((task) => validListIds.contains(task.listId)
            ? task
            : task.copyWith(listId: TaskList.inboxId))
        .toList();

    final exportedAt =
        DateTime.tryParse(decoded['exportedAt'] as String? ?? '') ??
            DateTime.now();
    final updatedAt =
        DateTime.tryParse(decoded['updatedAt'] as String? ?? '') ?? exportedAt;

    return AppBackup(
      version: decoded['version'] as int? ?? currentVersion,
      exportedAt: exportedAt,
      updatedAt: updatedAt,
      lists: lists,
      tasks: tasks,
    );
  }
}
