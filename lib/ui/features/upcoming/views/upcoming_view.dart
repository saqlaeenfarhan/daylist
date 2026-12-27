import 'package:flutter/material.dart';

import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/task_actions_helper.dart';
import '../../../core/widgets/task_tile.dart';
import '../../home/view_models/todo_view_model.dart';

class UpcomingView extends StatelessWidget {
  const UpcomingView({super.key, required this.viewModel});

  final TodoViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final groups = viewModel.upcomingGroups;
    final now = viewModel.now;
    final today = viewModel.today;

    if (groups.isEmpty) {
      return const EmptyState(
        icon: Icons.calendar_month_outlined,
        title: 'Nothing scheduled ahead',
        subtitle:
            'Tasks with future due dates will appear here, grouped by day.',
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          children: [
            for (final group in groups) ...[
              SectionHeader(
                title: DateFormatters.formatUpcomingHeader(group.date, today)
                    .toUpperCase(),
                count: group.tasks.length,
              ),
              for (final task in group.tasks)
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
}
