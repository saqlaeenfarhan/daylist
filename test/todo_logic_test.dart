import 'package:daylist/data/repositories/todo_repository.dart';
import 'package:daylist/data/services/gist_sync_service.dart';
import 'package:daylist/data/services/local_storage_service.dart';
import 'package:daylist/data/services/notification_service.dart';
import 'package:daylist/domain/models/recurrence_rule.dart';
import 'package:daylist/domain/models/reminder_offset.dart';
import 'package:daylist/domain/models/subtask.dart';
import 'package:daylist/domain/models/task_list.dart';
import 'package:daylist/domain/models/task_priority.dart';
import 'package:daylist/domain/use_cases/recurrence_calculator.dart';
import 'package:daylist/ui/features/home/view_models/todo_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryGistSyncService implements GistSyncService {
  String? storedGistId;
  String? storedContent;
  DateTime storedUpdatedAt = DateTime.utc(2026, 12, 17);

  @override
  Future<String?> findExistingDaylistGist(String token) async => storedGistId;

  @override
  Future<String> createSecretGist({
    required String token,
    required String jsonContent,
  }) async {
    storedGistId = 'gist_secret_123';
    storedContent = jsonContent;
    storedUpdatedAt = DateTime.now().toUtc();
    return storedGistId!;
  }

  @override
  Future<RemoteGistPayload> fetchGist({
    required String token,
    required String gistId,
  }) async {
    if (storedContent == null || storedGistId != gistId) {
      throw const GistSyncException('Not found');
    }
    return RemoteGistPayload(
      gistId: gistId,
      content: storedContent!,
      gistUpdatedAt: storedUpdatedAt,
    );
  }

  @override
  Future<void> updateGist({
    required String token,
    required String gistId,
    required String jsonContent,
  }) async {
    storedGistId = gistId;
    storedContent = jsonContent;
    storedUpdatedAt = DateTime.now().toUtc();
  }
}

void main() {
  group('RecurrenceCalculator', () {
    test('calculates daily, weekly, and monthly dates with month-end clamping',
        () {
      expect(
        RecurrenceCalculator.nextOccurrence(
          DateTime(2026, 12, 17),
          RecurrenceRule.daily,
        ),
        DateTime(2026, 12, 18),
      );
      expect(
        RecurrenceCalculator.nextOccurrence(
          DateTime(2026, 12, 17),
          RecurrenceRule.weekly,
        ),
        DateTime(2026, 12, 24),
      );
      expect(
        RecurrenceCalculator.nextOccurrence(
          DateTime(2026, 1, 31),
          RecurrenceRule.monthly,
        ),
        DateTime(2026, 2, 28),
      );
      expect(
        RecurrenceCalculator.nextOccurrence(
          DateTime(2024, 1, 31),
          RecurrenceRule.monthly,
        ),
        DateTime(2024, 2, 29),
      );
      expect(
        RecurrenceCalculator.nextOccurrence(
          DateTime(2026, 12, 15),
          RecurrenceRule.monthly,
        ),
        DateTime(2027, 1, 15),
      );
    });

    test('calculates weekdays (Mon-Fri) and custom weekday sets', () {
      // 2026-12-18 is Friday -> next weekday is Monday 2026-12-21
      expect(
        RecurrenceCalculator.nextOccurrence(
          DateTime(2026, 12, 18),
          RecurrenceRule.weekdays,
        ),
        DateTime(2026, 12, 21),
      );
      // 2026-12-17 is Thursday -> next weekday is Friday 2026-12-18
      expect(
        RecurrenceCalculator.nextOccurrence(
          DateTime(2026, 12, 17),
          RecurrenceRule.weekdays,
        ),
        DateTime(2026, 12, 18),
      );

      // Custom Mon/Wed/Fri from Monday 2026-12-21 -> Wednesday 2026-12-23
      const mwf = [DateTime.monday, DateTime.wednesday, DateTime.friday];
      expect(
        RecurrenceCalculator.nextOccurrence(
          DateTime(2026, 12, 21),
          RecurrenceRule.customDays,
          customWeekdays: mwf,
        ),
        DateTime(2026, 12, 23),
      );
      // From Friday 2026-12-25 -> Monday 2026-12-28
      expect(
        RecurrenceCalculator.nextOccurrence(
          DateTime(2026, 12, 25),
          RecurrenceRule.customDays,
          customWeekdays: mwf,
        ),
        DateTime(2026, 12, 28),
      );
      expect(
        RecurrenceRule.formatSummary(RecurrenceRule.customDays, mwf),
        'Mon, Wed, Fri',
      );
    });
  });

  group('TodoViewModel', () {
    final fixedNow = DateTime(2026, 12, 17, 13, 30);

    Future<TodoViewModel> createLoadedViewModel({
      GistSyncService? gistSync,
      DateTime Function()? clock,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final vm = TodoViewModel(
        repository: TodoRepository(
          storage: LocalStorageService(preferences: prefs),
        ),
        notifications: const NoOpNotificationService(),
        gistSync: gistSync,
        clock: clock ?? () => fixedNow,
      );
      await vm.load();
      return vm;
    }

    test('seeds starter lists and sample tasks on first run', () async {
      final vm = await createLoadedViewModel();

      expect(vm.lists.map((l) => l.name), containsAll(['Personal', 'Work']));
      expect(vm.overdueTasks, isNotEmpty);
      expect(vm.todayTasks, isNotEmpty);
      expect(vm.upcomingGroups, isNotEmpty);
      expect(vm.inboxTasks, isNotEmpty);
    });

    test(
        'completing a recurring task logs completed snapshot, schedules next '
        'occurrence from original schedule, resets subtasks, and supports undo',
        () async {
      final vm = await createLoadedViewModel();
      final originalDate = DateTime(2026, 12, 17);

      final created = await vm.addTask(
        title: 'Weekly review',
        dueDate: originalDate,
        dueHour: 17,
        dueMinute: 0,
        priority: TaskPriority.high,
        recurrence: RecurrenceRule.weekly,
        reminderOffset: ReminderOffset.tenMinutes,
        subtasks: const [
          Subtask(id: 's1', title: 'Clear inbox', isCompleted: true),
          Subtask(id: 's2', title: 'Review calendar', isCompleted: true),
        ],
      );

      final undoToken = await vm.completeTask(created.id);
      expect(undoToken, isNotNull);
      expect(undoToken!.wasRecurring, isTrue);
      expect(undoToken.nextDueDate, DateTime(2026, 12, 24));

      final rescheduled = vm.taskById(created.id)!;
      expect(rescheduled.isCompleted, isFalse);
      expect(rescheduled.dueDate, DateTime(2026, 12, 24));
      expect(rescheduled.dueHour, 17);
      expect(rescheduled.dueMinute, 0);
      expect(rescheduled.subtasks.every((s) => !s.isCompleted), isTrue);

      expect(
        vm.completedTasks.any((t) => t.title == 'Weekly review'),
        isTrue,
      );

      await vm.undoCompletion(undoToken);
      final reverted = vm.taskById(created.id)!;
      expect(reverted.dueDate, originalDate);
      expect(reverted.subtasks.every((s) => s.isCompleted), isTrue);
      expect(
        vm.completedTasks.any((t) => t.title == 'Weekly review'),
        isFalse,
      );
    });

    test('rescheduleAllOverdueToToday moves all overdue tasks and supports undo',
        () async {
      final vm = await createLoadedViewModel();
      final initialOverdueCount = vm.overdueTasks.length;
      expect(initialOverdueCount, greaterThan(0));

      final snapshots = await vm.rescheduleAllOverdueToToday();
      expect(snapshots.length, initialOverdueCount);
      expect(vm.overdueTasks, isEmpty);

      await vm.restoreTaskSnapshots(snapshots);
      expect(vm.overdueTasks.length, initialOverdueCount);
    });

    test('deleting a custom list safely moves its tasks to Inbox', () async {
      final vm = await createLoadedViewModel();
      final workList = vm.lists.firstWhere((l) => l.name == 'Work');
      final workTaskIds =
          vm.tasksForList(workList.id).map((t) => t.id).toList();
      expect(workTaskIds, isNotEmpty);

      await vm.deleteList(workList.id);

      expect(vm.listById(workList.id), isNull);
      for (final id in workTaskIds) {
        expect(vm.taskById(id)?.listId, TaskList.inboxId);
      }
    });

    test('exports and imports JSON backup cleanly', () async {
      final vm = await createLoadedViewModel();
      await vm.addTask(
        title: 'Backup verification task',
        dueDate: DateTime(2026, 12, 20),
        priority: TaskPriority.medium,
        recurrence: RecurrenceRule.customDays,
        recurrenceWeekdays: const [DateTime.monday, DateTime.thursday],
      );

      final json = vm.exportBackupJson();

      SharedPreferences.setMockInitialValues({'daylist_seeded_v1': true});
      final prefs2 = await SharedPreferences.getInstance();
      final vm2 = TodoViewModel(
        repository: TodoRepository(
          storage: LocalStorageService(preferences: prefs2),
        ),
        notifications: const NoOpNotificationService(),
        clock: () => fixedNow,
      );
      await vm2.load();
      expect(vm2.tasks, isEmpty);

      final importedCount = await vm2.importBackupJson(json);
      expect(importedCount, vm.tasks.length);
      final restored = vm2.tasks.firstWhere(
        (t) => t.title == 'Backup verification task',
      );
      expect(restored.recurrence, RecurrenceRule.customDays);
      expect(restored.recurrenceWeekdays, [DateTime.monday, DateTime.thursday]);
    });

    test('syncs across two devices via Private GitHub Gist auto-discovery',
        () async {
      final fakeGist = _InMemoryGistSyncService();

      // Phone 1 at 13:30 creates a task and connects Gist sync
      var phone1Clock = DateTime(2026, 12, 17, 13, 30);
      final phone1 = await createLoadedViewModel(
        gistSync: fakeGist,
        clock: () => phone1Clock,
      );
      phone1Clock = DateTime(2026, 12, 17, 13, 35);
      await phone1.addTask(title: 'Synced from iPhone');

      final createOutcome =
          await phone1.configureAndSyncGist(token: 'ghp_test_token');
      expect(createOutcome, SyncOutcome.created);
      expect(phone1.syncConfig.gistId, 'gist_secret_123');

      // Phone 2 with older local state connects using ONLY the same token
      SharedPreferences.setMockInitialValues({'daylist_seeded_v1': true});
      final prefs2 = await SharedPreferences.getInstance();
      final phone2 = TodoViewModel(
        repository: TodoRepository(
          storage: LocalStorageService(preferences: prefs2),
        ),
        notifications: const NoOpNotificationService(),
        gistSync: fakeGist,
        clock: () => DateTime(2026, 12, 17, 13, 36),
      );
      await phone2.load();
      expect(phone2.tasks, isEmpty);

      final pullOutcome =
          await phone2.configureAndSyncGist(token: 'ghp_test_token');
      expect(pullOutcome, SyncOutcome.pulled);
      expect(phone2.syncConfig.gistId, 'gist_secret_123');
      expect(phone2.tasks.any((t) => t.title == 'Synced from iPhone'), isTrue);
    });
  });
}
