import 'package:flutter/material.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/list_icon_registry.dart';
import '../../../core/widgets/task_actions_helper.dart';
import '../../../core/widgets/task_tile.dart';
import '../../home/view_models/todo_view_model.dart';

class ListDetailView extends StatelessWidget {
  const ListDetailView({
    super.key,
    required this.viewModel,
    required this.listId,
  });

  final TodoViewModel viewModel;
  final String listId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final list = viewModel.listById(listId);
        if (list == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('List')),
            body: const EmptyState(
              icon: Icons.folder_off_outlined,
              title: 'List removed',
              subtitle: 'Any tasks from this list were moved to Inbox.',
            ),
          );
        }

        final tasks = viewModel.tasksForList(listId);
        final now = viewModel.now;

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 4,
            title: Row(
              children: [
                Icon(
                  ListIconRegistry.iconFor(list.iconKey),
                  color: Color(list.colorValue),
                  size: 24,
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    list.name,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          body: tasks.isEmpty
              ? EmptyState(
                  icon: ListIconRegistry.iconFor(list.iconKey),
                  title: 'No tasks in ${list.name}',
                  subtitle: 'Tap + to add a task directly to this list.',
                )
              : Center(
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
                          onToggleComplete: () =>
                              TaskActionsHelper.completeWithUndo(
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
                ),
          floatingActionButton: FloatingActionButton(
            tooltip: 'Add task to ${list.name}',
            onPressed: () => TaskActionsHelper.openQuickAdd(
              context,
              viewModel,
              initialListId: listId,
            ),
            child: const Icon(Icons.add_rounded, size: 28),
          ),
        );
      },
    );
  }
}
