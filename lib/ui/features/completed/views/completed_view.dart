import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/task_actions_helper.dart';
import '../../home/view_models/todo_view_model.dart';

class CompletedView extends StatelessWidget {
  const CompletedView({super.key, required this.viewModel});

  final TodoViewModel viewModel;

  Future<void> _confirmClearAll(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear completed log?'),
        content: const Text(
          'This permanently removes all completed tasks from the archive.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await viewModel.clearCompletedTasks();
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final completed = viewModel.completedTasks;
        final today = viewModel.today;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Completed'),
            actions: [
              if (completed.isNotEmpty)
                TextButton(
                  onPressed: () => _confirmClearAll(context),
                  child: const Text('Clear all'),
                ),
            ],
          ),
          body: completed.isEmpty
              ? const EmptyState(
                  icon: Icons.check_circle_outline_rounded,
                  title: 'No completed tasks yet',
                  subtitle:
                      'Finished tasks appear here so you can review or restore them anytime.',
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                      itemCount: completed.length,
                      itemBuilder: (context, index) {
                        final task = completed[index];
                        final list = viewModel.listById(task.listId);
                        final completedAt = task.completedAt ?? task.createdAt;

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
                                  size: 21,
                                  color: brightness == Brightness.dark
                                      ? AppColors.successDark
                                      : AppColors.successLight,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        task.title,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500,
                                          decoration:
                                              TextDecoration.lineThrough,
                                          color: AppColors.secondaryText(
                                              brightness),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Text(
                                            DateFormatters
                                                .formatCompletedTimestamp(
                                              completedAt,
                                              today,
                                            ),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppColors.mutedText(
                                                  brightness),
                                            ),
                                          ),
                                          if (list != null) ...[
                                            Text(
                                              ' · ${list.name}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppColors.mutedText(
                                                    brightness),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    await viewModel
                                        .restoreCompletedTask(task.id);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context)
                                      ..clearSnackBars()
                                      ..showSnackBar(
                                        SnackBar(
                                          content:
                                              Text('Restored "${task.title}"'),
                                        ),
                                      );
                                  },
                                  child: const Text('Restore'),
                                ),
                                IconButton(
                                  tooltip: 'Delete permanently',
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 19,
                                    color: AppColors.mutedText(brightness),
                                  ),
                                  onPressed: () =>
                                      TaskActionsHelper.deleteWithUndo(
                                    context,
                                    viewModel,
                                    task,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
        );
      },
    );
  }
}
