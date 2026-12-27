import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../domain/models/todo_task.dart';
import 'home_widget_bridge_stub.dart'
    if (dart.library.io) 'home_widget_bridge_io.dart' as hw;

abstract class HomeWidgetService {
  bool get isSupportedOnPlatform;
  Future<void> updateTodayWidget({
    required DateTime today,
    required List<TodoTask> overdueTasks,
    required List<TodoTask> todayTasks,
  });
  Future<bool> canPinWidget();
  Future<void> requestPinWidget();
}

class AndroidHomeWidgetService implements HomeWidgetService {
  const AndroidHomeWidgetService();

  static const String _androidProviderName = 'DaylistWidgetProvider';
  static final DateFormat _headerDate = DateFormat('EEE, MMM d');

  @override
  bool get isSupportedOnPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> updateTodayWidget({
    required DateTime today,
    required List<TodoTask> overdueTasks,
    required List<TodoTask> todayTasks,
  }) async {
    if (!isSupportedOnPlatform) return;

    try {
      final combined = <String>[
        for (final t in overdueTasks) '! ${t.title}',
        for (final t in todayTasks) '• ${t.title}',
      ];

      await hw.saveWidgetData('today_date', _headerDate.format(today));
      await hw.saveWidgetData('today_count', combined.length);
      await hw.saveWidgetData('overdue_count', overdueTasks.length);

      for (var i = 0; i < 5; i++) {
        final line = i < combined.length ? combined[i] : '';
        await hw.saveWidgetData('task_${i + 1}', line);
      }

      final extra = combined.length > 5 ? combined.length - 5 : 0;
      await hw.saveWidgetData('extra_count', extra);
      await hw.updateAndroidWidget(_androidProviderName);
    } catch (e) {
      debugPrint('HomeWidgetService update skipped: $e');
    }
  }

  @override
  Future<bool> canPinWidget() async {
    if (!isSupportedOnPlatform) return false;
    try {
      return await hw.isPinWidgetSupported();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> requestPinWidget() async {
    if (!isSupportedOnPlatform) return;
    try {
      await hw.requestPinAndroidWidget(_androidProviderName);
    } catch (e) {
      debugPrint('HomeWidgetService requestPin skipped: $e');
    }
  }
}

class NoOpHomeWidgetService implements HomeWidgetService {
  const NoOpHomeWidgetService();

  @override
  bool get isSupportedOnPlatform => false;

  @override
  Future<void> updateTodayWidget({
    required DateTime today,
    required List<TodoTask> overdueTasks,
    required List<TodoTask> todayTasks,
  }) async {}

  @override
  Future<bool> canPinWidget() async => false;

  @override
  Future<void> requestPinWidget() async {}
}
