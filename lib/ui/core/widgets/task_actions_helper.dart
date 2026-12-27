import 'package:flutter/material.dart';

import '../../../domain/models/task_list.dart';
import '../../../domain/models/todo_task.dart';
import '../../features/home/view_models/todo_view_model.dart';
import '../../features/task_editor/views/quick_add_sheet.dart';
import '../../features/task_editor/views/reschedule_sheet.dart';
import '../../features/task_editor/views/task_detail_sheet.dart';
import '../utils/app_haptics.dart';
import '../utils/date_formatters.dart';

class TaskActionsHelper {
  const TaskActionsHelper._();

  static Future<void> openQuickAdd(
    BuildContext context,
    TodoViewModel viewModel, {
    DateTime? initialDate,
    String initialListId = TaskList.inboxId,
  }) {
    AppHaptics.selection();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => QuickAddSheet(
        viewModel: viewModel,
        initialDate: initialDate,
        initialListId: initialListId,
      ),
    );
  }

  static Future<void> openTaskDetail(
    BuildContext context,
    TodoViewModel viewModel,
    TodoTask task,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => TaskDetailSheet(
        viewModel: viewModel,
        task: task,
      ),
    );
  }

  static Future<void> openReschedule(
    BuildContext context,
    TodoViewModel viewModel,
    TodoTask task,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (_) => RescheduleSheet(
        task: task,
        today: viewModel.today,
        onSelectDate: (date) async {
          AppHaptics.subtleConfirm();
          await viewModel.rescheduleTask(task.id, date);
          if (!context.mounted) return;
          final label = date == null
              ? 'Removed due date'
              : 'Moved to ${DateFormatters.formatDueDate(date, viewModel.today)}';
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(SnackBar(content: Text(label)));
        },
      ),
    );
  }

  static Future<void> completeWithUndo(
    BuildContext context,
    TodoViewModel viewModel,
    TodoTask task,
  ) async {
    final token = await viewModel.completeTask(task.id);
    if (token == null || !context.mounted) return;

    final message = token.wasRecurring
        ? 'Completed · Next due ${DateFormatters.formatDueDate(token.nextDueDate!, viewModel.today)}'
        : 'Completed "${task.title}"';

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              AppHaptics.selection();
              viewModel.undoCompletion(token);
            },
          ),
        ),
      );
  }

  static Future<void> deleteWithUndo(
    BuildContext context,
    TodoViewModel viewModel,
    TodoTask task,
  ) async {
    final removed = await viewModel.deleteTask(task.id);
    if (removed == null || !context.mounted) return;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "${removed.title}"'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              AppHaptics.selection();
              viewModel.restoreDeletedTask(removed);
            },
          ),
        ),
      );
  }
}
