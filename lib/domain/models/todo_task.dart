import 'package:flutter/foundation.dart';

import 'recurrence_rule.dart';
import 'reminder_offset.dart';
import 'subtask.dart';
import 'task_list.dart';
import 'task_priority.dart';

class TodoTask {
  const TodoTask({
    required this.id,
    required this.title,
    this.listId = TaskList.inboxId,
    this.dueDate,
    this.dueHour,
    this.dueMinute,
    this.priority = TaskPriority.none,
    this.recurrence = RecurrenceRule.none,
    this.recurrenceWeekdays = const [],
    this.reminderOffset = ReminderOffset.none,
    this.subtasks = const [],
    this.isCompleted = false,
    this.completedAt,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String listId;

  /// Calendar date only (year, month, day at 00:00 local time).
  final DateTime? dueDate;

  /// Optional time of day (0-23).
  final int? dueHour;

  /// Optional minute of hour (0-59).
  final int? dueMinute;

  final TaskPriority priority;
  final RecurrenceRule recurrence;

  /// ISO weekday numbers (1 = Monday .. 7 = Sunday) used when
  /// [recurrence] is [RecurrenceRule.customDays].
  final List<int> recurrenceWeekdays;

  final ReminderOffset reminderOffset;
  final List<Subtask> subtasks;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime createdAt;

  bool get hasDueDate => dueDate != null;

  bool get hasDueTime => dueDate != null && dueHour != null && dueMinute != null;

  String get recurrenceSummary =>
      RecurrenceRule.formatSummary(recurrence, recurrenceWeekdays);

  DateTime? get dueDateTime {
    final date = dueDate;
    if (date == null) return null;
    return DateTime(
      date.year,
      date.month,
      date.day,
      dueHour ?? 0,
      dueMinute ?? 0,
    );
  }

  DateTime? get reminderDateTime {
    if (!hasDueTime || !reminderOffset.isEnabled || isCompleted) return null;
    final scheduled = dueDateTime;
    if (scheduled == null) return null;
    return scheduled.subtract(Duration(minutes: reminderOffset.minutesBefore!));
  }

  int get completedSubtaskCount =>
      subtasks.where((subtask) => subtask.isCompleted).length;

  bool isOverdue(DateTime now) {
    if (isCompleted || dueDate == null) return false;
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    if (dueDay.isBefore(today)) return true;
    if (dueDay == today && hasDueTime) {
      return dueDateTime!.isBefore(now);
    }
    return false;
  }

  bool isDueOnDay(DateTime day) {
    if (dueDate == null) return false;
    return dueDate!.year == day.year &&
        dueDate!.month == day.month &&
        dueDate!.day == day.day;
  }

  TodoTask copyWith({
    String? id,
    String? title,
    String? listId,
    DateTime? dueDate,
    bool clearDueDate = false,
    int? dueHour,
    int? dueMinute,
    bool clearDueTime = false,
    TaskPriority? priority,
    RecurrenceRule? recurrence,
    List<int>? recurrenceWeekdays,
    ReminderOffset? reminderOffset,
    List<Subtask>? subtasks,
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? createdAt,
  }) {
    final nextDueDate = clearDueDate ? null : (dueDate ?? this.dueDate);
    final shouldClearTime = clearDueDate || clearDueTime || nextDueDate == null;
    final nextHour = shouldClearTime ? null : (dueHour ?? this.dueHour);
    final nextMinute = shouldClearTime ? null : (dueMinute ?? this.dueMinute);
    final nextReminder = (nextHour == null || nextMinute == null)
        ? ReminderOffset.none
        : (reminderOffset ?? this.reminderOffset);
    final nextRecurrence = recurrence ?? this.recurrence;
    final nextWeekdays = nextRecurrence == RecurrenceRule.customDays
        ? RecurrenceRule.normalizeWeekdays(
            recurrenceWeekdays ?? this.recurrenceWeekdays,
          )
        : const <int>[];

    return TodoTask(
      id: id ?? this.id,
      title: title ?? this.title,
      listId: listId ?? this.listId,
      dueDate: nextDueDate == null
          ? null
          : DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day),
      dueHour: nextHour,
      dueMinute: nextMinute,
      priority: priority ?? this.priority,
      recurrence: nextRecurrence,
      recurrenceWeekdays: nextWeekdays,
      reminderOffset: nextReminder,
      subtasks: subtasks ?? this.subtasks,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'listId': listId,
      'dueDate': dueDate?.toIso8601String(),
      'dueHour': dueHour,
      'dueMinute': dueMinute,
      'priority': priority.name,
      'recurrence': recurrence.name,
      if (recurrenceWeekdays.isNotEmpty)
        'recurrenceWeekdays': recurrenceWeekdays,
      'reminderOffset': reminderOffset.name,
      'subtasks': subtasks.map((s) => s.toJson()).toList(),
      'isCompleted': isCompleted,
      'completedAt': completedAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory TodoTask.fromJson(Map<String, dynamic> json) {
    final rawDue = json['dueDate'] as String?;
    final parsedDue = rawDue != null ? DateTime.tryParse(rawDue) : null;
    final rawCompleted = json['completedAt'] as String?;
    final rawCreated = json['createdAt'] as String?;
    final rawSubtasks = json['subtasks'] as List<dynamic>? ?? const [];
    final rawWeekdays =
        json['recurrenceWeekdays'] as List<dynamic>? ?? const [];

    return TodoTask(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      listId: json['listId'] as String? ?? TaskList.inboxId,
      dueDate: parsedDue == null
          ? null
          : DateTime(parsedDue.year, parsedDue.month, parsedDue.day),
      dueHour: json['dueHour'] as int?,
      dueMinute: json['dueMinute'] as int?,
      priority: TaskPriority.fromName(json['priority'] as String?),
      recurrence: RecurrenceRule.fromName(json['recurrence'] as String?),
      recurrenceWeekdays: RecurrenceRule.normalizeWeekdays(
        rawWeekdays.whereType<int>(),
      ),
      reminderOffset:
          ReminderOffset.fromName(json['reminderOffset'] as String?),
      subtasks: rawSubtasks
          .whereType<Map<String, dynamic>>()
          .map(Subtask.fromJson)
          .toList(),
      isCompleted: json['isCompleted'] as bool? ?? false,
      completedAt:
          rawCompleted != null ? DateTime.tryParse(rawCompleted) : null,
      createdAt: (rawCreated != null ? DateTime.tryParse(rawCreated) : null) ??
          DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TodoTask &&
        other.id == id &&
        other.title == title &&
        other.listId == listId &&
        other.dueDate == dueDate &&
        other.dueHour == dueHour &&
        other.dueMinute == dueMinute &&
        other.priority == priority &&
        other.recurrence == recurrence &&
        listEquals(other.recurrenceWeekdays, recurrenceWeekdays) &&
        other.reminderOffset == reminderOffset &&
        listEquals(other.subtasks, subtasks) &&
        other.isCompleted == isCompleted &&
        other.completedAt == completedAt &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        listId,
        dueDate,
        dueHour,
        dueMinute,
        priority,
        recurrence,
        Object.hashAll(recurrenceWeekdays),
        reminderOffset,
        Object.hashAll(subtasks),
        isCompleted,
        completedAt,
        createdAt,
      );
}
