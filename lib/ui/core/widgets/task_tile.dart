import 'package:flutter/material.dart';

import '../../../domain/models/task_list.dart';
import '../../../domain/models/task_priority.dart';
import '../../../domain/models/todo_task.dart';
import '../theme/app_theme.dart';
import '../utils/app_haptics.dart';
import '../utils/date_formatters.dart';

class TaskTile extends StatefulWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.now,
    required this.onToggleComplete,
    required this.onTap,
    required this.onDelete,
    this.onReschedule,
    this.onToggleSubtask,
    this.taskList,
    this.showListBadge = false,
    this.showDueDate = true,
  });

  final TodoTask task;
  final DateTime now;
  final VoidCallback onToggleComplete;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback? onReschedule;
  final ValueChanged<String>? onToggleSubtask;
  final TaskList? taskList;
  final bool showListBadge;
  final bool showDueDate;

  @override
  State<TaskTile> createState() => _TaskTileState();
}

class _TaskTileState extends State<TaskTile> {
  bool _subtasksExpanded = false;
  bool _checkPressed = false;

  void _handleCompleteTap() {
    AppHaptics.taskCompleted();
    setState(() => _checkPressed = true);
    Future<void>.delayed(const Duration(milliseconds: 110), () {
      if (mounted) {
        setState(() => _checkPressed = false);
      }
      widget.onToggleComplete();
    });
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final brightness = Theme.of(context).brightness;
    final today = DateTime(widget.now.year, widget.now.month, widget.now.day);
    final isOverdue = task.isOverdue(widget.now);
    final priorityColor = AppColors.priorityColor(task.priority, brightness);
    final secondaryColor = AppColors.secondaryText(brightness);
    final overdueColor = AppColors.overdueColor(brightness);
    final canExpandSubtasks =
        task.subtasks.isNotEmpty && !task.isCompleted && widget.onToggleSubtask != null;

    final metadataChips = <Widget>[];

    if (widget.showDueDate && task.dueDate != null) {
      final dateText = DateFormatters.formatDueDate(task.dueDate!, today);
      final timeText = task.hasDueTime
          ? ' · ${DateFormatters.formatTime(task.dueHour!, task.dueMinute!)}'
          : '';
      metadataChips.add(
        _MetaItem(
          icon: Icons.calendar_today_rounded,
          label: '$dateText$timeText',
          color: isOverdue ? overdueColor : secondaryColor,
        ),
      );
    } else if (!widget.showDueDate && task.hasDueTime) {
      metadataChips.add(
        _MetaItem(
          icon: Icons.schedule_rounded,
          label: DateFormatters.formatTime(task.dueHour!, task.dueMinute!),
          color: isOverdue ? overdueColor : secondaryColor,
        ),
      );
    }

    if (task.reminderOffset.isEnabled && task.hasDueTime) {
      metadataChips.add(
        _MetaItem(
          icon: Icons.notifications_none_rounded,
          label: task.reminderOffset.minutesBefore == 0
              ? 'At time'
              : '${task.reminderOffset.minutesBefore}m',
          color: secondaryColor,
        ),
      );
    }

    if (task.recurrence.isRepeating) {
      metadataChips.add(
        _MetaItem(
          icon: Icons.repeat_rounded,
          label: task.recurrenceSummary,
          color: secondaryColor,
        ),
      );
    }

    if (task.subtasks.isNotEmpty) {
      final subtaskMeta = _MetaItem(
        icon: Icons.checklist_rounded,
        label: '${task.completedSubtaskCount}/${task.subtasks.length}',
        color: _subtasksExpanded
            ? Theme.of(context).colorScheme.primary
            : secondaryColor,
        trailingIcon: canExpandSubtasks
            ? (_subtasksExpanded
                ? Icons.keyboard_arrow_up_rounded
                : Icons.keyboard_arrow_down_rounded)
            : null,
      );

      metadataChips.add(
        canExpandSubtasks
            ? InkWell(
                key: Key('expand_subtasks_${task.id}'),
                borderRadius: BorderRadius.circular(6),
                onTap: () {
                  AppHaptics.selection();
                  setState(() => _subtasksExpanded = !_subtasksExpanded);
                },
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  child: subtaskMeta,
                ),
              )
            : subtaskMeta,
      );
    }

    if (widget.showListBadge && widget.taskList != null) {
      metadataChips.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: Color(widget.taskList!.colorValue),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              widget.taskList!.name,
              style: TextStyle(
                fontSize: 12,
                color: secondaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    final tileCard = Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderColor(brightness)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: _TaskCheckbox(
                      isCompleted: task.isCompleted || _checkPressed,
                      priority: task.priority,
                      ringColor: priorityColor,
                      onTap: _handleCompleteTap,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w500,
                                    height: 1.3,
                                    decoration: task.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: task.isCompleted
                                        ? secondaryColor
                                        : null,
                                  ),
                        ),
                        if (metadataChips.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 10,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: metadataChips,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (task.priority != TaskPriority.none && !task.isCompleted)
                    Padding(
                      padding: const EdgeInsets.only(left: 8, top: 4),
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: priorityColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: (canExpandSubtasks && _subtasksExpanded)
                    ? Padding(
                        padding: const EdgeInsets.only(left: 34, top: 10),
                        child: Column(
                          children: [
                            for (final sub in task.subtasks)
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () {
                                  AppHaptics.subtaskToggled();
                                  widget.onToggleSubtask?.call(sub.id);
                                },
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 5),
                                  child: Row(
                                    children: [
                                      AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 140),
                                        width: 17,
                                        height: 17,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: sub.isCompleted
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                              : Colors.transparent,
                                          border: Border.all(
                                            color: sub.isCompleted
                                                ? Theme.of(context)
                                                    .colorScheme
                                                    .primary
                                                : AppColors.mutedText(
                                                    brightness),
                                            width: 1.5,
                                          ),
                                        ),
                                        child: sub.isCompleted
                                            ? const Icon(
                                                Icons.check_rounded,
                                                size: 11,
                                                color: Colors.white,
                                              )
                                            : null,
                                      ),
                                      const SizedBox(width: 9),
                                      Expanded(
                                        child: Text(
                                          sub.title,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            decoration: sub.isCompleted
                                                ? TextDecoration.lineThrough
                                                : null,
                                            color: sub.isCompleted
                                                ? secondaryColor
                                                : null,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey('task_dismiss_${task.id}'),
        direction: widget.onReschedule != null
            ? DismissDirection.horizontal
            : DismissDirection.endToStart,
        confirmDismiss: (direction) async {
          AppHaptics.swipeTriggered();
          if (direction == DismissDirection.startToEnd) {
            widget.onReschedule?.call();
            return false;
          }
          return true;
        },
        onDismissed: (direction) {
          if (direction == DismissDirection.endToStart) {
            widget.onDelete();
          }
        },
        background: Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color:
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.event_rounded,
                size: 20,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Reschedule',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
        secondaryBackground: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: overdueColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Delete',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: overdueColor,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: overdueColor,
              ),
            ],
          ),
        ),
        child: tileCard,
      ),
    );
  }
}

class _TaskCheckbox extends StatelessWidget {
  const _TaskCheckbox({
    required this.isCompleted,
    required this.priority,
    required this.ringColor,
    required this.onTap,
  });

  final bool isCompleted;
  final TaskPriority priority;
  final Color ringColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fillColor = isCompleted
        ? Theme.of(context).colorScheme.primary
        : (priority != TaskPriority.none
            ? ringColor.withValues(alpha: 0.10)
            : Colors.transparent);

    return Semantics(
      button: true,
      checked: isCompleted,
      label: isCompleted ? 'Completed task' : 'Complete task',
      child: InkResponse(
        onTap: onTap,
        radius: 20,
        child: AnimatedScale(
          scale: isCompleted ? 1.12 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fillColor,
              border: Border.all(
                color: isCompleted
                    ? Theme.of(context).colorScheme.primary
                    : ringColor,
                width: priority != TaskPriority.none ? 2.0 : 1.6,
              ),
            ),
            child: isCompleted
                ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                : null,
          ),
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.icon,
    required this.label,
    required this.color,
    this.trailingIcon,
  });

  final IconData icon;
  final String label;
  final Color color;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
        if (trailingIcon != null) ...[
          const SizedBox(width: 1),
          Icon(trailingIcon, size: 15, color: color),
        ],
      ],
    );
  }
}
