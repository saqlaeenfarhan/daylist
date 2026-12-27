import 'package:flutter/material.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/task_actions_helper.dart';
import '../../../core/widgets/task_tile.dart';
import '../../home/view_models/todo_view_model.dart';

class InboxView extends StatelessWidget {
  const InboxView({super.key, required this.viewModel});

  final TodoViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final tasks = viewModel.inboxTasks;
    final now = viewModel.now;

    if (tasks.isEmpty) {
      return const EmptyState(
        icon: Icons.inbox_outlined,
        title: 'Inbox is clear',
        subtitle:
            'Capture quick thoughts here and organize them into lists later.',
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          itemCount: tasks.length,
          itemBuilder: (context, index) {
            final task = tasks[index];
            return TaskTile(
              task: task,
              now: now,
              showListBadge: false,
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
            );
          },
        ),
      ),
    );
  }
}
