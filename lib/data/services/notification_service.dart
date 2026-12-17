import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/models/todo_task.dart';

abstract class NotificationService {
  bool get isSupportedOnPlatform;
  Future<void> initialize();
  Future<bool> requestPermissions();
  Future<void> syncTaskReminder(TodoTask task);
  Future<void> cancelTaskReminder(String taskId);
  Future<void> resyncAll(List<TodoTask> tasks);
}

class LocalNotificationService implements NotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String _channelId = 'daylist_task_reminders';
  static const String _channelName = 'Task Reminders';
  static const String _channelDescription =
      'Local reminders for scheduled tasks in Daylist';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  @override
  bool get isSupportedOnPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows;
  }

  @override
  Future<void> initialize() async {
    if (_initialized || !isSupportedOnPlatform) return;
    try {
      tz.initializeTimeZones();
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const windowsSettings = WindowsInitializationSettings(
        appName: 'Daylist',
        appUserModelId: 'com.daylist.daylist',
        guid: '4f3d6b28-9c61-4f88-a2cb-910e6d8812af',
      );
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
        windows: windowsSettings,
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init skipped: $e');
    }
  }

  @override
  Future<bool> requestPermissions() async {
    if (!isSupportedOnPlatform) return false;
    if (!_initialized) {
      await initialize();
    }
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return (await android?.requestNotificationsPermission()) ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        return (await ios?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            )) ??
            false;
      }
      return true;
    } catch (e) {
      debugPrint('NotificationService permission request failed: $e');
      return false;
    }
  }

  @override
  Future<void> syncTaskReminder(TodoTask task) async {
    if (!isSupportedOnPlatform) return;
    if (!_initialized) {
      await initialize();
      if (!_initialized) return;
    }

    final notificationId = _notificationIdFor(task.id);
    final reminderAt = task.reminderDateTime;

    if (reminderAt == null || !reminderAt.isAfter(DateTime.now())) {
      await cancelTaskReminder(task.id);
      return;
    }

    try {
      await requestPermissions();
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
        windows: WindowsNotificationDetails(),
      );

      final scheduledDate = tz.TZDateTime.from(reminderAt.toUtc(), tz.UTC);
      final body = task.reminderOffset.minutesBefore == 0
          ? 'Due now'
          : 'Due in ${task.reminderOffset.label.replaceAll(' before', '')}';

      await _plugin.zonedSchedule(
        id: notificationId,
        title: task.title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: task.id,
      );
    } catch (e) {
      debugPrint('NotificationService schedule failed for ${task.id}: $e');
    }
  }

  @override
  Future<void> cancelTaskReminder(String taskId) async {
    if (!isSupportedOnPlatform || !_initialized) return;
    try {
      await _plugin.cancel(id: _notificationIdFor(taskId));
    } catch (e) {
      debugPrint('NotificationService cancel failed for $taskId: $e');
    }
  }

  @override
  Future<void> resyncAll(List<TodoTask> tasks) async {
    if (!isSupportedOnPlatform) return;
    if (!_initialized) {
      await initialize();
      if (!_initialized) return;
    }
    try {
      await _plugin.cancelAll();
      for (final task in tasks) {
        if (!task.isCompleted && task.reminderDateTime != null) {
          await syncTaskReminder(task);
        }
      }
    } catch (e) {
      debugPrint('NotificationService resyncAll failed: $e');
    }
  }

  int _notificationIdFor(String taskId) {
    // Stable positive 31-bit integer hash for plugin notification IDs.
    var hash = 0x811c9dc5;
    for (final unit in taskId.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }
}

class NoOpNotificationService implements NotificationService {
  const NoOpNotificationService();

  @override
  bool get isSupportedOnPlatform => false;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async => false;

  @override
  Future<void> syncTaskReminder(TodoTask task) async {}

  @override
  Future<void> cancelTaskReminder(String taskId) async {}

  @override
  Future<void> resyncAll(List<TodoTask> tasks) async {}
}
