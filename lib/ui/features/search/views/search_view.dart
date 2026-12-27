import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/task_actions_helper.dart';
import '../../../core/widgets/task_tile.dart';
import '../../home/view_models/todo_view_model.dart';

class SearchView extends StatefulWidget {
  const SearchView({super.key, required this.viewModel});

  final TodoViewModel viewModel;

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            key: const Key('search_input_field'),
            controller: _controller,
            autofocus: true,
            onChanged: (value) => setState(() => _query = value),
            style: const TextStyle(fontSize: 16),
            decoration: InputDecoration(
              hintText: 'Search tasks or subtasks…',
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _controller.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
            ),
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          if (_query.trim().isEmpty) {
            return const EmptyState(
              icon: Icons.search_rounded,
              title: 'Find any task fast',
              subtitle:
                  'Search by task title or subtask text across active and completed tasks.',
            );
          }

          final results = widget.viewModel.searchTasks(_query);
          if (results.isEmpty) {
            return EmptyState(
              icon: Icons.search_off_rounded,
              title: 'No matches for "$_query"',
              subtitle: 'Try a different keyword or check your spelling.',
            );
          }

          final now = widget.viewModel.now;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                itemCount: results.length,
                itemBuilder: (context, index) {
                  final task = results[index];
                  if (task.isCompleted) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.borderColor(brightness),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 20,
                              color: AppColors.mutedText(brightness),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                task.title,
                                style: TextStyle(
                                  fontSize: 15,
                                  decoration: TextDecoration.lineThrough,
                                  color: AppColors.secondaryText(brightness),
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => widget.viewModel
                                  .restoreCompletedTask(task.id),
                              child: const Text('Restore'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return TaskTile(
                    task: task,
                    now: now,
                    taskList: widget.viewModel.listById(task.listId),
                    showListBadge: true,
                    showDueDate: true,
                    onToggleComplete: () => TaskActionsHelper.completeWithUndo(
                      context,
                      widget.viewModel,
                      task,
                    ),
                    onToggleSubtask: (subId) =>
                        widget.viewModel.toggleSubtask(task.id, subId),
                    onTap: () => TaskActionsHelper.openTaskDetail(
                      context,
                      widget.viewModel,
                      task,
                    ),
                    onReschedule: () => TaskActionsHelper.openReschedule(
                      context,
                      widget.viewModel,
                      task,
                    ),
                    onDelete: () => TaskActionsHelper.deleteWithUndo(
                      context,
                      widget.viewModel,
                      task,
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
