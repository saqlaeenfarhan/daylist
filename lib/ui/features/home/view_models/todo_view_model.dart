import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../data/repositories/todo_repository.dart';
import '../../../../data/services/gist_sync_service.dart';
import '../../../../data/services/home_widget_service.dart';
import '../../../../data/services/local_storage_service.dart';
import '../../../../data/services/notification_service.dart';
import '../../../../domain/models/recurrence_rule.dart';
import '../../../../domain/models/reminder_offset.dart';
import '../../../../domain/models/subtask.dart';
import '../../../../domain/models/task_list.dart';
import '../../../../domain/models/task_priority.dart';
import '../../../../domain/models/todo_task.dart';
import '../../../../domain/use_cases/recurrence_calculator.dart';

class UpcomingDayGroup {
  const UpcomingDayGroup({
    required this.date,
    required this.tasks,
  });

  final DateTime date;
  final List<TodoTask> tasks;
}

class CompletionUndoToken {
  const CompletionUndoToken({
    required this.previousTask,
    this.archivedTaskId,
    this.nextDueDate,
  });

  final TodoTask previousTask;
  final String? archivedTaskId;
  final DateTime? nextDueDate;

  bool get wasRecurring => nextDueDate != null;
}

enum SyncOutcome {
  pulled,
  pushed,
  upToDate,
  created,
  notConfigured,
}

class TodoViewModel extends ChangeNotifier {
  TodoViewModel({
    required TodoRepository repository,
    required NotificationService notifications,
    GistSyncService? gistSync,
    HomeWidgetService? homeWidget,
    DateTime Function()? clock,
  })  : _repository = repository,
        _notifications = notifications,
        _gistSync = gistSync ?? const NoOpGistSyncService(),
        _homeWidget = homeWidget ?? const NoOpHomeWidgetService(),
        _clock = clock ?? DateTime.now;

  final TodoRepository _repository;
  final NotificationService _notifications;
  final GistSyncService _gistSync;
  final HomeWidgetService _homeWidget;
  final DateTime Function() _clock;

  List<TaskList> _lists = const [];
  List<TodoTask> _tasks = const [];
  ThemeMode _themeMode = ThemeMode.system;
  DateTime _localUpdatedAt = DateTime.fromMillisecondsSinceEpoch(0);
  GistSyncConfig _syncConfig = const GistSyncConfig();
  bool _isLoading = true;
  bool _isSyncing = false;
  String? _lastSyncError;
  Timer? _autoSyncTimer;
  int _idCounter = 0;

  List<TaskList> get lists => List.unmodifiable(_lists);
  List<TodoTask> get tasks => List.unmodifiable(_tasks);
  ThemeMode get themeMode => _themeMode;
  DateTime get localUpdatedAt => _localUpdatedAt;
  GistSyncConfig get syncConfig => _syncConfig;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  String? get lastSyncError => _lastSyncError;
  bool get notificationsSupported => _notifications.isSupportedOnPlatform;
  bool get homeWidgetSupported => _homeWidget.isSupportedOnPlatform;

  DateTime get now => _clock();
  DateTime get today {
    final current = now;
    return DateTime(current.year, current.month, current.day);
  }

  @override
  void dispose() {
    _autoSyncTimer?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _notifications.initialize();
      final snapshot = await _repository.loadInitialData(now: now);
      _lists = List.of(snapshot.lists);
      _tasks = List.of(snapshot.tasks);
      _themeMode = snapshot.themeMode;
      _localUpdatedAt = snapshot.localUpdatedAt;
      _syncConfig = snapshot.syncConfig;
      await _notifications.resyncAll(_tasks);
      await _refreshHomeWidget();
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    if (_syncConfig.isConfigured) {
      unawaited(syncWithGist(silent: true));
    }
  }

  // ---------------------------------------------------------------------------
  // Smart Queries
  // ---------------------------------------------------------------------------

  /// Active tasks strictly before today's calendar date.
  List<TodoTask> get overdueTasks {
    final todayDate = today;
    final items = _tasks.where((task) {
      if (task.isCompleted || task.dueDate == null) return false;
      return task.dueDate!.isBefore(todayDate);
    }).toList();
    items.sort(_compareScheduledTasks);
    return items;
  }

  /// Active tasks scheduled for today's calendar date.
  List<TodoTask> get todayTasks {
    final todayDate = today;
    final items = _tasks.where((task) {
      if (task.isCompleted || task.dueDate == null) return false;
      return task.isDueOnDay(todayDate);
    }).toList();
    items.sort(_compareScheduledTasks);
    return items;
  }

  int get todayBadgeCount => overdueTasks.length + todayTasks.length;

  /// Active tasks scheduled strictly after today, grouped chronologically.
  List<UpcomingDayGroup> get upcomingGroups {
    final todayDate = today;
    final grouped = <DateTime, List<TodoTask>>{};

    for (final task in _tasks) {
      if (task.isCompleted || task.dueDate == null) continue;
      final due = task.dueDate!;
      if (!due.isAfter(todayDate)) continue;
      grouped.putIfAbsent(due, () => []).add(task);
    }

    final sortedDates = grouped.keys.toList()..sort();
    return sortedDates.map((date) {
      final dayTasks = grouped[date]!..sort(_compareScheduledTasks);
      return UpcomingDayGroup(date: date, tasks: dayTasks);
    }).toList();
  }

  /// Active tasks belonging to Inbox.
  List<TodoTask> get inboxTasks {
    final items = _tasks
        .where((task) => !task.isCompleted && task.listId == TaskList.inboxId)
        .toList();
    items.sort(_compareListTasks);
    return items;
  }

  /// Active tasks belonging to a specific custom list.
  List<TodoTask> tasksForList(String listId) {
    final items = _tasks
        .where((task) => !task.isCompleted && task.listId == listId)
        .toList();
    items.sort(_compareListTasks);
    return items;
  }

  int activeCountForList(String listId) {
    return _tasks
        .where((task) => !task.isCompleted && task.listId == listId)
        .length;
  }

  /// Completed tasks sorted most recently completed first.
  List<TodoTask> get completedTasks {
    final items = _tasks.where((task) => task.isCompleted).toList();
    items.sort((a, b) {
      final aTime = a.completedAt ?? a.createdAt;
      final bTime = b.completedAt ?? b.createdAt;
      return bTime.compareTo(aTime);
    });
    return items;
  }

  TaskList? listById(String listId) {
    for (final list in _lists) {
      if (list.id == listId) return list;
    }
    return null;
  }

  TodoTask? taskById(String taskId) {
    for (final task in _tasks) {
      if (task.id == taskId) return task;
    }
    return null;
  }

  List<TodoTask> searchTasks(String query, {bool includeCompleted = true}) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return const [];

    final matches = _tasks.where((task) {
      if (!includeCompleted && task.isCompleted) return false;
      if (task.title.toLowerCase().contains(normalized)) return true;
      return task.subtasks
          .any((sub) => sub.title.toLowerCase().contains(normalized));
    }).toList();

    matches.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      return _compareListTasks(a, b);
    });
    return matches;
  }

  // ---------------------------------------------------------------------------
  // Task Mutations
  // ---------------------------------------------------------------------------

  Future<TodoTask> addTask({
    required String title,
    String listId = TaskList.inboxId,
    DateTime? dueDate,
    int? dueHour,
    int? dueMinute,
    TaskPriority priority = TaskPriority.none,
    RecurrenceRule recurrence = RecurrenceRule.none,
    List<int> recurrenceWeekdays = const [],
    ReminderOffset reminderOffset = ReminderOffset.none,
    List<Subtask> subtasks = const [],
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Task title cannot be empty.');
    }

    // If a repeating rule is chosen without a date, anchor it to today.
    final resolvedDate = (dueDate == null && recurrence.isRepeating)
        ? today
        : (dueDate == null
            ? null
            : DateTime(dueDate.year, dueDate.month, dueDate.day));

    final hasTime = resolvedDate != null && dueHour != null && dueMinute != null;
    final normalizedWeekdays = recurrence == RecurrenceRule.customDays
        ? RecurrenceRule.normalizeWeekdays(
            recurrenceWeekdays.isEmpty && resolvedDate != null
                ? [resolvedDate.weekday]
                : recurrenceWeekdays,
          )
        : const <int>[];

    final task = TodoTask(
      id: _generateId('task'),
      title: trimmed,
      listId: listId,
      dueDate: resolvedDate,
      dueHour: hasTime ? dueHour : null,
      dueMinute: hasTime ? dueMinute : null,
      priority: priority,
      recurrence: recurrence,
      recurrenceWeekdays: normalizedWeekdays,
      reminderOffset: hasTime ? reminderOffset : ReminderOffset.none,
      subtasks: List.unmodifiable(subtasks),
      createdAt: now,
    );

    _tasks = [..._tasks, task];
    notifyListeners();
    await _persistTasksAndTouch();
    await _notifications.syncTaskReminder(task);
    return task;
  }

  Future<void> updateTask(TodoTask updated) async {
    final index = _tasks.indexWhere((task) => task.id == updated.id);
    if (index == -1) return;

    var normalized = (updated.dueDate == null && updated.recurrence.isRepeating)
        ? updated.copyWith(dueDate: today)
        : updated;

    if (normalized.recurrence == RecurrenceRule.customDays &&
        normalized.recurrenceWeekdays.isEmpty) {
      normalized = normalized.copyWith(
        recurrenceWeekdays: [(normalized.dueDate ?? today).weekday],
      );
    }

    final next = List<TodoTask>.of(_tasks);
    next[index] = normalized;
    _tasks = next;
    notifyListeners();
    await _persistTasksAndTouch();
    await _notifications.syncTaskReminder(normalized);
  }

  /// Completes a task. For recurring tasks, logs a completed snapshot in the
  /// Completed archive and schedules the next occurrence from the original
  /// schedule while resetting all subtasks to unchecked.
  Future<CompletionUndoToken?> completeTask(String taskId) async {
    final index = _tasks.indexWhere((task) => task.id == taskId);
    if (index == -1) return null;

    final task = _tasks[index];
    if (task.isCompleted) return null;

    final completedTime = now;
    final next = List<TodoTask>.of(_tasks);

    if (task.recurrence.isRepeating) {
      final archivedId = _generateId('done');
      final archivedInstance = task.copyWith(
        id: archivedId,
        recurrence: RecurrenceRule.none,
        recurrenceWeekdays: const [],
        reminderOffset: ReminderOffset.none,
        isCompleted: true,
        completedAt: completedTime,
      );

      final anchorDate = task.dueDate ?? today;
      final nextDate = RecurrenceCalculator.nextOccurrence(
        anchorDate,
        task.recurrence,
        customWeekdays: task.recurrenceWeekdays,
      );

      final resetSubtasks = task.subtasks
          .map((sub) => sub.copyWith(isCompleted: false))
          .toList();

      final rescheduledTask = task.copyWith(
        dueDate: nextDate,
        subtasks: resetSubtasks,
        isCompleted: false,
        clearCompletedAt: true,
      );

      next[index] = rescheduledTask;
      next.add(archivedInstance);
      _tasks = next;
      notifyListeners();
      await _persistTasksAndTouch();
      await _notifications.syncTaskReminder(rescheduledTask);

      return CompletionUndoToken(
        previousTask: task,
        archivedTaskId: archivedId,
        nextDueDate: nextDate,
      );
    } else {
      final completedTask = task.copyWith(
        isCompleted: true,
        completedAt: completedTime,
      );
      next[index] = completedTask;
      _tasks = next;
      notifyListeners();
      await _persistTasksAndTouch();
      await _notifications.cancelTaskReminder(task.id);

      return CompletionUndoToken(previousTask: task);
    }
  }

  Future<void> undoCompletion(CompletionUndoToken token) async {
    final next = List<TodoTask>.of(_tasks);
    if (token.archivedTaskId != null) {
      next.removeWhere((task) => task.id == token.archivedTaskId);
    }
    final index =
        next.indexWhere((task) => task.id == token.previousTask.id);
    if (index != -1) {
      next[index] = token.previousTask;
    } else {
      next.add(token.previousTask);
    }
    _tasks = next;
    notifyListeners();
    await _persistTasksAndTouch();
    await _notifications.syncTaskReminder(token.previousTask);
  }

  Future<void> restoreCompletedTask(String taskId) async {
    final index = _tasks.indexWhere((task) => task.id == taskId);
    if (index == -1) return;

    final restored = _tasks[index].copyWith(
      isCompleted: false,
      clearCompletedAt: true,
    );
    final next = List<TodoTask>.of(_tasks);
    next[index] = restored;
    _tasks = next;
    notifyListeners();
    await _persistTasksAndTouch();
    await _notifications.syncTaskReminder(restored);
  }

  Future<TodoTask?> deleteTask(String taskId) async {
    final index = _tasks.indexWhere((task) => task.id == taskId);
    if (index == -1) return null;

    final removed = _tasks[index];
    final next = List<TodoTask>.of(_tasks)..removeAt(index);
    _tasks = next;
    notifyListeners();
    await _persistTasksAndTouch();
    await _notifications.cancelTaskReminder(taskId);
    return removed;
  }

  Future<void> restoreDeletedTask(TodoTask task) async {
    if (_tasks.any((existing) => existing.id == task.id)) return;
    _tasks = [..._tasks, task];
    notifyListeners();
    await _persistTasksAndTouch();
    await _notifications.syncTaskReminder(task);
  }

  Future<void> rescheduleTask(String taskId, DateTime? newDate) async {
    final index = _tasks.indexWhere((task) => task.id == taskId);
    if (index == -1) return;

    final current = _tasks[index];
    final updated = newDate == null
        ? current.copyWith(clearDueDate: true, recurrence: RecurrenceRule.none)
        : current.copyWith(
            dueDate: DateTime(newDate.year, newDate.month, newDate.day),
          );

    final next = List<TodoTask>.of(_tasks);
    next[index] = updated;
    _tasks = next;
    notifyListeners();
    await _persistTasksAndTouch();
    await _notifications.syncTaskReminder(updated);
  }

  /// Moves all overdue tasks to Today, returning their previous snapshots for Undo.
  Future<List<TodoTask>> rescheduleAllOverdueToToday() async {
    final todayDate = today;
    final previousSnapshots = <TodoTask>[];
    final next = List<TodoTask>.of(_tasks);

    for (var i = 0; i < next.length; i++) {
      final task = next[i];
      if (!task.isCompleted &&
          task.dueDate != null &&
          task.dueDate!.isBefore(todayDate)) {
        previousSnapshots.add(task);
        next[i] = task.copyWith(dueDate: todayDate);
      }
    }

    if (previousSnapshots.isEmpty) return const [];

    _tasks = next;
    notifyListeners();
    await _persistTasksAndTouch();

    for (final previous in previousSnapshots) {
      final updated = taskById(previous.id);
      if (updated != null) {
        await _notifications.syncTaskReminder(updated);
      }
    }
    return previousSnapshots;
  }

  Future<void> restoreTaskSnapshots(List<TodoTask> snapshots) async {
    if (snapshots.isEmpty) return;
    final map = {for (final t in snapshots) t.id: t};
    _tasks = _tasks.map((task) => map[task.id] ?? task).toList();
    notifyListeners();
    await _persistTasksAndTouch();
    for (final snapshot in snapshots) {
      await _notifications.syncTaskReminder(snapshot);
    }
  }

  Future<void> toggleSubtask(String taskId, String subtaskId) async {
    final task = taskById(taskId);
    if (task == null) return;
    final updatedSubtasks = task.subtasks.map((sub) {
      if (sub.id != subtaskId) return sub;
      return sub.copyWith(isCompleted: !sub.isCompleted);
    }).toList();
    await updateTask(task.copyWith(subtasks: updatedSubtasks));
  }

  Future<void> clearCompletedTasks() async {
    final hadCompleted = _tasks.any((t) => t.isCompleted);
    if (!hadCompleted) return;
    _tasks = _tasks.where((t) => !t.isCompleted).toList();
    notifyListeners();
    await _persistTasksAndTouch();
  }

  // ---------------------------------------------------------------------------
  // Custom Lists CRUD
  // ---------------------------------------------------------------------------

  Future<TaskList> addList({
    required String name,
    required int colorValue,
    required String iconKey,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('List name cannot be empty.');
    }

    final newList = TaskList(
      id: _generateId('list'),
      name: trimmed,
      colorValue: colorValue,
      iconKey: iconKey,
    );
    _lists = [..._lists, newList];
    notifyListeners();
    await _persistListsAndTouch();
    return newList;
  }

  Future<void> updateList(TaskList updated) async {
    final index = _lists.indexWhere((list) => list.id == updated.id);
    if (index == -1) return;
    final next = List<TaskList>.of(_lists);
    next[index] = updated;
    _lists = next;
    notifyListeners();
    await _persistListsAndTouch();
  }

  Future<void> deleteList(String listId) async {
    _lists = _lists.where((list) => list.id != listId).toList();
    // Preserve tasks by moving them safely to Inbox.
    _tasks = _tasks
        .map((task) => task.listId == listId
            ? task.copyWith(listId: TaskList.inboxId)
            : task)
        .toList();
    notifyListeners();
    await _repository.saveLists(_lists);
    await _persistTasksAndTouch();
  }

  // ---------------------------------------------------------------------------
  // Private GitHub Gist Sync
  // ---------------------------------------------------------------------------

  Future<SyncOutcome> configureAndSyncGist({
    required String token,
    String gistId = '',
  }) async {
    final cleanedToken = token.trim();
    if (cleanedToken.isEmpty) {
      throw const GistSyncException('Please enter your GitHub token.');
    }

    _syncConfig = _syncConfig.copyWith(
      token: cleanedToken,
      gistId: gistId.trim(),
    );
    await _repository.saveGistSyncConfig(_syncConfig);
    notifyListeners();

    return syncWithGist();
  }

  Future<void> disconnectGistSync() async {
    _autoSyncTimer?.cancel();
    _syncConfig = const GistSyncConfig();
    _lastSyncError = null;
    await _repository.saveGistSyncConfig(_syncConfig);
    notifyListeners();
  }

  /// Smart two-way sync using a private GitHub Gist (`daylist_sync.json`).
  ///
  /// - If no Gist ID is stored yet, auto-discovers an existing `daylist_sync.json`
  ///   Gist on the account, or creates a new secret Gist if none exists.
  /// - Compares remote `updatedAt` vs local `localUpdatedAt` and pulls or pushes
  ///   whichever side is newer.
  Future<SyncOutcome> syncWithGist({bool silent = false}) async {
    if (!_syncConfig.isConfigured) return SyncOutcome.notConfigured;
    if (_isSyncing) return SyncOutcome.upToDate;

    _isSyncing = true;
    _lastSyncError = null;
    notifyListeners();

    try {
      final token = _syncConfig.token;
      var gistId = _syncConfig.gistId;

      if (gistId.isEmpty) {
        final discovered = await _gistSync.findExistingDaylistGist(token);
        if (discovered != null && discovered.isNotEmpty) {
          gistId = discovered;
        } else {
          final createdId = await _gistSync.createSecretGist(
            token: token,
            jsonContent: exportBackupJson(),
          );
          _syncConfig = _syncConfig.copyWith(
            gistId: createdId,
            lastSyncedAt: now.toUtc(),
          );
          await _repository.saveGistSyncConfig(_syncConfig);
          return SyncOutcome.created;
        }
      }

      final remote = await _gistSync.fetchGist(token: token, gistId: gistId);
      final remoteBackup = _repository.parseBackupJson(remote.content);
      final remoteTimestamp = remoteBackup.updatedAt.toUtc();
      final localTimestamp = _localUpdatedAt.toUtc();

      SyncOutcome outcome;
      if (remoteTimestamp.isAfter(localTimestamp)) {
        _lists = List.of(remoteBackup.lists);
        _tasks = List.of(remoteBackup.tasks);
        _localUpdatedAt = remoteTimestamp;
        await _repository.saveLists(_lists);
        await _repository.saveTasks(_tasks);
        await _repository.saveLocalUpdatedAt(_localUpdatedAt);
        await _notifications.resyncAll(_tasks);
        await _refreshHomeWidget();
        outcome = SyncOutcome.pulled;
      } else if (localTimestamp.isAfter(remoteTimestamp)) {
        await _gistSync.updateGist(
          token: token,
          gistId: gistId,
          jsonContent: exportBackupJson(),
        );
        outcome = SyncOutcome.pushed;
      } else {
        outcome = SyncOutcome.upToDate;
      }

      _syncConfig = _syncConfig.copyWith(
        gistId: gistId,
        lastSyncedAt: now.toUtc(),
      );
      await _repository.saveGistSyncConfig(_syncConfig);
      return outcome;
    } catch (e) {
      _lastSyncError = e.toString();
      if (!silent) rethrow;
      return SyncOutcome.upToDate;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> forcePushToGist() async {
    if (!_syncConfig.isConfigured) {
      throw const GistSyncException('Connect GitHub Gist sync first.');
    }
    _isSyncing = true;
    _lastSyncError = null;
    notifyListeners();
    try {
      final token = _syncConfig.token;
      var gistId = _syncConfig.gistId;
      _localUpdatedAt = now.toUtc();
      await _repository.saveLocalUpdatedAt(_localUpdatedAt);
      final payload = exportBackupJson();

      if (gistId.isEmpty) {
        gistId = await _gistSync.createSecretGist(
          token: token,
          jsonContent: payload,
        );
      } else {
        await _gistSync.updateGist(
          token: token,
          gistId: gistId,
          jsonContent: payload,
        );
      }
      _syncConfig = _syncConfig.copyWith(
        gistId: gistId,
        lastSyncedAt: now.toUtc(),
      );
      await _repository.saveGistSyncConfig(_syncConfig);
    } catch (e) {
      _lastSyncError = e.toString();
      rethrow;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<int> forcePullFromGist() async {
    if (!_syncConfig.isConfigured || !_syncConfig.hasGistId) {
      throw const GistSyncException('Connect GitHub Gist sync first.');
    }
    _isSyncing = true;
    _lastSyncError = null;
    notifyListeners();
    try {
      final remote = await _gistSync.fetchGist(
        token: _syncConfig.token,
        gistId: _syncConfig.gistId,
      );
      final backup = _repository.parseBackupJson(remote.content);
      _lists = List.of(backup.lists);
      _tasks = List.of(backup.tasks);
      _localUpdatedAt = backup.updatedAt.toUtc();
      await _repository.saveLists(_lists);
      await _repository.saveTasks(_tasks);
      await _repository.saveLocalUpdatedAt(_localUpdatedAt);
      await _notifications.resyncAll(_tasks);
      await _refreshHomeWidget();

      _syncConfig = _syncConfig.copyWith(lastSyncedAt: now.toUtc());
      await _repository.saveGistSyncConfig(_syncConfig);
      return _tasks.length;
    } catch (e) {
      _lastSyncError = e.toString();
      rethrow;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Theme, Backup & Home Widget
  // ---------------------------------------------------------------------------

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _repository.saveThemeMode(mode);
  }

  String exportBackupJson() {
    return _repository.exportBackupJson(
      lists: _lists,
      tasks: _tasks,
      updatedAt: _localUpdatedAt,
    );
  }

  Future<int> importBackupJson(String rawJson) async {
    final backup = _repository.parseBackupJson(rawJson);
    _lists = List.of(backup.lists);
    _tasks = List.of(backup.tasks);
    _localUpdatedAt = now.toUtc();
    notifyListeners();
    await _repository.saveLists(_lists);
    await _repository.saveTasks(_tasks);
    await _repository.saveLocalUpdatedAt(_localUpdatedAt);
    await _notifications.resyncAll(_tasks);
    await _refreshHomeWidget();
    _scheduleAutoSync();
    return _tasks.length;
  }

  Future<bool> requestNotificationPermissions() {
    return _notifications.requestPermissions();
  }

  Future<bool> canPinHomeWidget() => _homeWidget.canPinWidget();

  Future<void> requestPinHomeWidget() async {
    await _refreshHomeWidget();
    await _homeWidget.requestPinWidget();
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  Future<void> _persistTasksAndTouch() async {
    _localUpdatedAt = now.toUtc();
    await _repository.saveTasks(_tasks);
    await _repository.saveLocalUpdatedAt(_localUpdatedAt);
    await _refreshHomeWidget();
    _scheduleAutoSync();
  }

  Future<void> _persistListsAndTouch() async {
    _localUpdatedAt = now.toUtc();
    await _repository.saveLists(_lists);
    await _repository.saveLocalUpdatedAt(_localUpdatedAt);
    _scheduleAutoSync();
  }

  Future<void> _refreshHomeWidget() async {
    await _homeWidget.updateTodayWidget(
      today: today,
      overdueTasks: overdueTasks,
      todayTasks: todayTasks,
    );
  }

  void _scheduleAutoSync() {
    if (!_syncConfig.isConfigured || !_syncConfig.hasGistId) return;
    _autoSyncTimer?.cancel();
    _autoSyncTimer = Timer(const Duration(seconds: 3), () {
      unawaited(syncWithGist(silent: true));
    });
  }

  String _generateId(String prefix) {
    _idCounter++;
    return '${prefix}_${now.microsecondsSinceEpoch}_$_idCounter';
  }

  int _compareScheduledTasks(TodoTask a, TodoTask b) {
    final dateCompare = (a.dueDate ?? DateTime(9999))
        .compareTo(b.dueDate ?? DateTime(9999));
    if (dateCompare != 0) return dateCompare;

    if (a.hasDueTime != b.hasDueTime) {
      return a.hasDueTime ? -1 : 1;
    }
    if (a.hasDueTime && b.hasDueTime) {
      final aMinutes = a.dueHour! * 60 + a.dueMinute!;
      final bMinutes = b.dueHour! * 60 + b.dueMinute!;
      if (aMinutes != bMinutes) return aMinutes.compareTo(bMinutes);
    }

    final priorityCompare = b.priority.weight.compareTo(a.priority.weight);
    if (priorityCompare != 0) return priorityCompare;

    return a.createdAt.compareTo(b.createdAt);
  }

  int _compareListTasks(TodoTask a, TodoTask b) {
    if (a.hasDueDate != b.hasDueDate) {
      return a.hasDueDate ? -1 : 1;
    }
    if (a.hasDueDate && b.hasDueDate) {
      final scheduled = _compareScheduledTasks(a, b);
      if (scheduled != 0) return scheduled;
    }
    final priorityCompare = b.priority.weight.compareTo(a.priority.weight);
    if (priorityCompare != 0) return priorityCompare;
    return b.createdAt.compareTo(a.createdAt);
  }
}
