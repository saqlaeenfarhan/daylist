import 'package:flutter/material.dart';

import '../../domain/models/app_backup.dart';
import '../../domain/models/recurrence_rule.dart';
import '../../domain/models/reminder_offset.dart';
import '../../domain/models/subtask.dart';
import '../../domain/models/task_list.dart';
import '../../domain/models/task_priority.dart';
import '../../domain/models/todo_task.dart';
import '../services/local_storage_service.dart';

class TodoSnapshot {
  const TodoSnapshot({
    required this.lists,
    required this.tasks,
    required this.themeMode,
    required this.localUpdatedAt,
    required this.syncConfig,
  });

  final List<TaskList> lists;
  final List<TodoTask> tasks;
  final ThemeMode themeMode;
  final DateTime localUpdatedAt;
  final GistSyncConfig syncConfig;
}

class TodoRepository {
  TodoRepository({required LocalStorageService storage}) : _storage = storage;

  final LocalStorageService _storage;

  Future<TodoSnapshot> loadInitialData({DateTime? now}) async {
    final reference = now ?? DateTime.now();
    final themeMode = await _storage.loadThemeMode();
    final syncConfig = await _storage.loadGistSyncConfig();
    final isSeeded = await _storage.isSeeded();

    if (!isSeeded) {
      final starterLists = _createStarterLists();
      final starterTasks = _createStarterTasks(reference);
      await saveLists(starterLists);
      await saveTasks(starterTasks);
      await _storage.saveLocalUpdatedAt(reference);
      await _storage.markSeeded();
      return TodoSnapshot(
        lists: starterLists,
        tasks: starterTasks,
        themeMode: themeMode,
        localUpdatedAt: reference,
        syncConfig: syncConfig,
      );
    }

    final rawLists = await _storage.loadRawLists();
    final rawTasks = await _storage.loadRawTasks();
    final localUpdatedAt =
        (await _storage.loadLocalUpdatedAt()) ?? DateTime.fromMillisecondsSinceEpoch(0);

    final lists = rawLists
        .map(TaskList.fromJson)
        .where((list) => list.id.isNotEmpty && list.id != TaskList.inboxId)
        .toList();

    final tasks = rawTasks
        .map(TodoTask.fromJson)
        .where((task) => task.id.isNotEmpty)
        .toList();

    return TodoSnapshot(
      lists: lists,
      tasks: tasks,
      themeMode: themeMode,
      localUpdatedAt: localUpdatedAt,
      syncConfig: syncConfig,
    );
  }

  Future<void> saveLists(List<TaskList> lists) async {
    await _storage.saveRawLists(lists.map((l) => l.toJson()).toList());
  }

  Future<void> saveTasks(List<TodoTask> tasks) async {
    await _storage.saveRawTasks(tasks.map((t) => t.toJson()).toList());
  }

  Future<void> saveLocalUpdatedAt(DateTime timestamp) async {
    await _storage.saveLocalUpdatedAt(timestamp);
  }

  Future<void> saveGistSyncConfig(GistSyncConfig config) async {
    await _storage.saveGistSyncConfig(config);
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    await _storage.saveThemeMode(mode);
  }

  String exportBackupJson({
    required List<TaskList> lists,
    required List<TodoTask> tasks,
    DateTime? updatedAt,
  }) {
    final now = DateTime.now();
    final backup = AppBackup(
      version: AppBackup.currentVersion,
      exportedAt: now,
      updatedAt: updatedAt ?? now,
      lists: lists,
      tasks: tasks,
    );
    return backup.toPrettyJson();
  }

  AppBackup parseBackupJson(String rawJson) {
    return AppBackup.fromJsonString(rawJson);
  }

  List<TaskList> _createStarterLists() {
    return const [
      TaskList(
        id: 'list_personal',
        name: 'Personal',
        colorValue: 0xFF3B82F6,
        iconKey: 'home',
      ),
      TaskList(
        id: 'list_work',
        name: 'Work',
        colorValue: 0xFF8B5CF6,
        iconKey: 'work',
      ),
    ];
  }

  List<TodoTask> _createStarterTasks(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final tomorrow = today.add(const Duration(days: 1));
    final nextWeek = today.add(const Duration(days: 4));

    return [
      TodoTask(
        id: 'seed_overdue_1',
        title: 'Review monthly budget & subscriptions',
        listId: 'list_personal',
        dueDate: yesterday,
        priority: TaskPriority.high,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      TodoTask(
        id: 'seed_today_subtasks',
        title: 'Plan weekly sprint priorities',
        listId: 'list_work',
        dueDate: today,
        dueHour: 16,
        dueMinute: 0,
        priority: TaskPriority.medium,
        reminderOffset: ReminderOffset.thirtyMinutes,
        subtasks: const [
          Subtask(
            id: 'sub_1',
            title: 'Check open blockers',
            isCompleted: true,
          ),
          Subtask(
            id: 'sub_2',
            title: 'Confirm design handoff items',
          ),
          Subtask(
            id: 'sub_3',
            title: 'Share summary in team channel',
          ),
        ],
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      TodoTask(
        id: 'seed_today_recurring',
        title: '20-minute evening walk',
        listId: 'list_personal',
        dueDate: today,
        dueHour: 18,
        dueMinute: 30,
        priority: TaskPriority.low,
        recurrence: RecurrenceRule.daily,
        reminderOffset: ReminderOffset.tenMinutes,
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      TodoTask(
        id: 'seed_upcoming_1',
        title: 'Pick up groceries for the weekend',
        listId: 'list_personal',
        dueDate: tomorrow,
        priority: TaskPriority.low,
        subtasks: const [
          Subtask(id: 'sub_4', title: 'Fresh produce'),
          Subtask(id: 'sub_5', title: 'Coffee beans'),
        ],
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      TodoTask(
        id: 'seed_upcoming_2',
        title: 'Prepare project demo slides',
        listId: 'list_work',
        dueDate: nextWeek,
        priority: TaskPriority.high,
        recurrence: RecurrenceRule.weekly,
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
      TodoTask(
        id: 'seed_inbox_1',
        title: 'Try swiping right to reschedule or left to delete',
        listId: TaskList.inboxId,
        createdAt: now,
      ),
    ];
  }
}
