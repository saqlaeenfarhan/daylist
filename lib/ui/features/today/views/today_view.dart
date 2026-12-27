import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/task_actions_helper.dart';
import '../../../core/widgets/task_tile.dart';
import '../../home/view_models/todo_view_model.dart';

class TodayView extends StatelessWidget {
  const TodayView({super.key, required this.viewModel});

  final TodoViewModel viewModel;

  Future<void> _handleRefresh(BuildContext context) async {
    try {
      final outcome = await viewModel.syncWithGist();
      if (!context.mounted) return;
      AppHaptics.subtleConfirm();
      final msg = switch (outcome) {
        SyncOutcome.pulled => 'Synced latest tasks from GitHub Gist',
        SyncOutcome.pushed => 'Pushed local changes to GitHub Gist',
        SyncOutcome.created => 'Created private GitHub Gist backup',
        SyncOutcome.upToDate => 'Already up to date',
        SyncOutcome.notConfigured => null,
      };
      if (msg != null) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final overdue = viewModel.overdueTasks;
    final todayTasks = viewModel.todayTasks;
    final now = viewModel.now;
    final today = viewModel.today;

    Widget content;
    if (overdue.isEmpty && todayTasks.isEmpty) {
      content = LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: constraints.maxHeight,
            child: EmptyState(
              icon: Icons.wb_sunny_outlined,
              title: 'All clear for today',
              subtitle:
                  '${DateFormatters.todaySubtitle(today)}\nTap + to add something for today.',
            ),
          ),
        ),
      );
    } else {
      content = Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 6),
                child: Text(
                  DateFormatters.todaySubtitle(today),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.secondaryText(brightness),
                  ),
                ),
              ),
              if (overdue.isNotEmpty) ...[
                SectionHeader(
                  title: 'OVERDUE',
                  count: overdue.length,
                  accentColor: AppColors.overdueColor(brightness),
                  actionLabel: 'Reschedule all to Today',
                  onAction: () async {
                    AppHaptics.subtleConfirm();
                    final snapshots =
                        await viewModel.rescheduleAllOverdueToToday();
                    if (snapshots.isEmpty || !context.mounted) return;
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            'Moved ${snapshots.length} overdue '
                            '${snapshots.length == 1 ? 'task' : 'tasks'} to Today',
                          ),
                          action: SnackBarAction(
                            label: 'Undo',
                            onPressed: () =>
                                viewModel.restoreTaskSnapshots(snapshots),
                          ),
                        ),
                      );
                  },
                ),
                for (final task in overdue)
                  TaskTile(
                    task: task,
                    now: now,
                    taskList: viewModel.listById(task.listId),
                    showListBadge: true,
                    showDueDate: true,
                    onToggleComplete: () => TaskActionsHelper.completeWithUndo(
                      context,
                      viewModel,
                      task,
                    ),
                    onToggleSubtask: (subId) =>
                        viewModel.toggleSubtask(task.id, subId),
                    onTap: () => TaskActionsHelper.openTaskDetail(
                      context,
                      viewModel,
                      task,
                    ),
                    onReschedule: () => TaskActionsHelper.openReschedule(
                      context,
                      viewModel,
                      task,
                    ),
                    onDelete: () => TaskActionsHelper.deleteWithUndo(
                      context,
                      viewModel,
                      task,
                    ),
                  ),
              ],
              if (todayTasks.isNotEmpty) ...[
                SectionHeader(
                  title: 'TODAY',
                  count: todayTasks.length,
                ),
                for (final task in todayTasks)
                  TaskTile(
                    task: task,
                    now: now,
                    taskList: viewModel.listById(task.listId),
                    showListBadge: true,
                    showDueDate: false,
                    onToggleComplete: () => TaskActionsHelper.completeWithUndo(
                      context,
                      viewModel,
                      task,
                    ),
                    onToggleSubtask: (subId) =>
                        viewModel.toggleSubtask(task.id, subId),
                    onTap: () => TaskActionsHelper.openTaskDetail(
                      context,
                      viewModel,
                      task,
                    ),
                    onReschedule: () => TaskActionsHelper.openReschedule(
                      context,
                      viewModel,
                      task,
                    ),
                    onDelete: () => TaskActionsHelper.deleteWithUndo(
                      context,
                      viewModel,
                      task,
                    ),
                  ),
              ],
            ],
          ),
        ),
      );
    }

    if (!viewModel.syncConfig.isConfigured) {
      return content;
    }

    return RefreshIndicator(
      onRefresh: () => _handleRefresh(context),
      child: content,
    );
  }
}
