import 'package:flutter/material.dart';

import '../../../../domain/models/recurrence_rule.dart';
import '../../../../domain/models/reminder_offset.dart';
import '../../../../domain/models/subtask.dart';
import '../../../../domain/models/task_list.dart';
import '../../../../domain/models/task_priority.dart';
import '../../../../domain/models/todo_task.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/list_icon_registry.dart';
import '../../home/view_models/todo_view_model.dart';

class TaskDetailSheet extends StatefulWidget {
  const TaskDetailSheet({
    super.key,
    required this.viewModel,
    required this.task,
  });

  final TodoViewModel viewModel;
  final TodoTask task;

  @override
  State<TaskDetailSheet> createState() => _TaskDetailSheetState();
}

class _TaskDetailSheetState extends State<TaskDetailSheet> {
  late final TextEditingController _titleController;
  final _subtaskController = TextEditingController();

  late String _listId;
  DateTime? _dueDate;
  int? _dueHour;
  int? _dueMinute;
  late TaskPriority _priority;
  late RecurrenceRule _recurrence;
  late List<int> _recurrenceWeekdays;
  late ReminderOffset _reminderOffset;
  late List<Subtask> _subtasks;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _titleController = TextEditingController(text: task.title);
    _listId = task.listId;
    _dueDate = task.dueDate;
    _dueHour = task.dueHour;
    _dueMinute = task.dueMinute;
    _priority = task.priority;
    _recurrence = task.recurrence;
    _recurrenceWeekdays = List.of(task.recurrenceWeekdays);
    _reminderOffset = task.reminderOffset;
    _subtasks = List.of(task.subtasks);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtaskController.dispose();
    super.dispose();
  }

  Future<void> _saveAndClose() async {
    final trimmed = _titleController.text.trim();
    if (trimmed.isEmpty) return;

    AppHaptics.subtleConfirm();
    final updated = widget.task.copyWith(
      title: trimmed,
      listId: _listId,
      dueDate: _dueDate,
      clearDueDate: _dueDate == null,
      dueHour: _dueHour,
      dueMinute: _dueMinute,
      clearDueTime: _dueHour == null || _dueMinute == null,
      priority: _priority,
      recurrence: _recurrence,
      recurrenceWeekdays: _recurrenceWeekdays,
      reminderOffset: _reminderOffset,
      subtasks: _subtasks,
    );

    await widget.viewModel.updateTask(updated);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _addSubtask() {
    final title = _subtaskController.text.trim();
    if (title.isEmpty) return;
    AppHaptics.selection();
    setState(() {
      _subtasks = [
        ..._subtasks,
        Subtask(
          id: 'sub_${DateTime.now().microsecondsSinceEpoch}_${_subtasks.length}',
          title: title,
        ),
      ];
      _subtaskController.clear();
    });
  }

  void _toggleCustomWeekday(int weekday) {
    AppHaptics.selection();
    setState(() {
      final updated = Set<int>.of(_recurrenceWeekdays);
      if (updated.contains(weekday)) {
        if (updated.length > 1) updated.remove(weekday);
      } else {
        updated.add(weekday);
      }
      _recurrenceWeekdays = RecurrenceRule.normalizeWeekdays(updated);
    });
  }

  Future<void> _pickDate() async {
    final today = widget.viewModel.today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? today,
      firstDate: DateTime(today.year - 2),
      lastDate: DateTime(today.year + 10),
    );
    if (picked != null) {
      AppHaptics.selection();
      setState(() {
        _dueDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _pickTime() async {
    final initial = (_dueHour != null && _dueMinute != null)
        ? TimeOfDay(hour: _dueHour!, minute: _dueMinute!)
        : const TimeOfDay(hour: 9, minute: 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      AppHaptics.selection();
      setState(() {
        _dueDate ??= widget.viewModel.today;
        _dueHour = picked.hour;
        _dueMinute = picked.minute;
        if (_reminderOffset == ReminderOffset.none) {
          _reminderOffset = ReminderOffset.atTime;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final today = widget.viewModel.today;
    final lists = widget.viewModel.lists;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.84,
        minChildSize: 0.5,
        maxChildSize: 0.94,
        builder: (context, scrollController) {
          return SafeArea(
            top: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 12, 6),
                  child: Column(
                    children: [
                      Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.borderColor(brightness),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            'Task Details',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: 'Delete task',
                            onPressed: () async {
                              AppHaptics.swipeTriggered();
                              await widget.viewModel.deleteTask(widget.task.id);
                              if (context.mounted) {
                                Navigator.of(context).pop();
                              }
                            },
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.overdueColor(brightness),
                            ),
                          ),
                          const SizedBox(width: 4),
                          FilledButton(
                            key: const Key('task_detail_save_button'),
                            onPressed: _saveAndClose,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 9,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text('Save'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
                    children: [
                      TextField(
                        key: const Key('task_detail_title_field'),
                        controller: _titleController,
                        textCapitalization: TextCapitalization.sentences,
                        maxLines: null,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Task title',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Schedule & Reminder section
                      _DetailCard(
                        children: [
                          _DetailRow(
                            icon: Icons.calendar_today_rounded,
                            label: 'Due date',
                            value: _dueDate == null
                                ? 'No date'
                                : DateFormatters.formatDueDate(
                                    _dueDate!, today),
                            onTap: _pickDate,
                            trailingAction: _dueDate != null
                                ? IconButton(
                                    tooltip: 'Clear date',
                                    icon: const Icon(Icons.close_rounded,
                                        size: 18),
                                    onPressed: () => setState(() {
                                      _dueDate = null;
                                      _dueHour = null;
                                      _dueMinute = null;
                                      _reminderOffset = ReminderOffset.none;
                                      _recurrence = RecurrenceRule.none;
                                      _recurrenceWeekdays = const [];
                                    }),
                                  )
                                : null,
                          ),
                          const Divider(indent: 44),
                          _DetailRow(
                            icon: Icons.schedule_rounded,
                            label: 'Due time',
                            value: (_dueHour != null && _dueMinute != null)
                                ? DateFormatters.formatTime(
                                    _dueHour!, _dueMinute!)
                                : 'None',
                            onTap: _pickTime,
                            trailingAction: (_dueHour != null)
                                ? IconButton(
                                    tooltip: 'Clear time',
                                    icon: const Icon(Icons.close_rounded,
                                        size: 18),
                                    onPressed: () => setState(() {
                                      _dueHour = null;
                                      _dueMinute = null;
                                      _reminderOffset = ReminderOffset.none;
                                    }),
                                  )
                                : null,
                          ),
                          if (_dueHour != null && _dueMinute != null) ...[
                            const Divider(indent: 44),
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(14, 10, 14, 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.notifications_none_rounded,
                                        size: 19,
                                        color:
                                            AppColors.secondaryText(brightness),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        'Reminder',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.secondaryText(
                                              brightness),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final offset
                                          in ReminderOffset.values)
                                        ChoiceChip(
                                          label: Text(offset.label),
                                          selected: _reminderOffset == offset,
                                          onSelected: (_) {
                                            AppHaptics.selection();
                                            setState(
                                              () => _reminderOffset = offset,
                                            );
                                          },
                                          visualDensity: VisualDensity.compact,
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const Divider(indent: 44),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.repeat_rounded,
                                      size: 19,
                                      color:
                                          AppColors.secondaryText(brightness),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Repeat',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color:
                                            AppColors.secondaryText(brightness),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final rule in RecurrenceRule.values)
                                      ChoiceChip(
                                        label: Text(rule == RecurrenceRule.none
                                            ? 'Never'
                                            : rule.label),
                                        selected: _recurrence == rule,
                                        onSelected: (_) {
                                          AppHaptics.selection();
                                          setState(() {
                                            _recurrence = rule;
                                            if (rule.isRepeating &&
                                                _dueDate == null) {
                                              _dueDate = today;
                                            }
                                            if (rule ==
                                                    RecurrenceRule.customDays &&
                                                _recurrenceWeekdays.isEmpty) {
                                              _recurrenceWeekdays = [
                                                (_dueDate ?? today).weekday,
                                              ];
                                            }
                                          });
                                        },
                                        visualDensity: VisualDensity.compact,
                                      ),
                                  ],
                                ),
                                if (_recurrence ==
                                    RecurrenceRule.customDays) ...[
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      for (final entry in RecurrenceRule
                                          .shortWeekdayNames.entries)
                                        _DetailWeekdayPill(
                                          label: entry.value,
                                          selected: _recurrenceWeekdays
                                              .contains(entry.key),
                                          onTap: () =>
                                              _toggleCustomWeekday(entry.key),
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Priority & List section
                      _DetailCard(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.flag_outlined,
                                      size: 19,
                                      color:
                                          AppColors.secondaryText(brightness),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Priority',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color:
                                            AppColors.secondaryText(brightness),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final priority in TaskPriority.values)
                                      ChoiceChip(
                                        label: Text(priority.label),
                                        avatar: priority == TaskPriority.none
                                            ? null
                                            : Container(
                                                width: 8,
                                                height: 8,
                                                decoration: BoxDecoration(
                                                  color:
                                                      AppColors.priorityColor(
                                                    priority,
                                                    brightness,
                                                  ),
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                        selected: _priority == priority,
                                        onSelected: (_) {
                                          AppHaptics.selection();
                                          setState(() => _priority = priority);
                                        },
                                        visualDensity: VisualDensity.compact,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const Divider(indent: 44),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.folder_outlined,
                                      size: 19,
                                      color:
                                          AppColors.secondaryText(brightness),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'List',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color:
                                            AppColors.secondaryText(brightness),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    ChoiceChip(
                                      label: const Text('Inbox'),
                                      avatar: const Icon(
                                        Icons.inbox_rounded,
                                        size: 15,
                                      ),
                                      selected: _listId == TaskList.inboxId,
                                      onSelected: (_) {
                                        AppHaptics.selection();
                                        setState(
                                          () => _listId = TaskList.inboxId,
                                        );
                                      },
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    for (final list in lists)
                                      ChoiceChip(
                                        label: Text(list.name),
                                        avatar: Icon(
                                          ListIconRegistry.iconFor(
                                              list.iconKey),
                                          size: 15,
                                          color: Color(list.colorValue),
                                        ),
                                        selected: _listId == list.id,
                                        onSelected: (_) {
                                          AppHaptics.selection();
                                          setState(() => _listId = list.id);
                                        },
                                        visualDensity: VisualDensity.compact,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Subtasks section
                      _DetailCard(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.checklist_rounded,
                                  size: 19,
                                  color: AppColors.secondaryText(brightness),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Subtasks',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.secondaryText(brightness),
                                  ),
                                ),
                                const Spacer(),
                                if (_subtasks.isNotEmpty)
                                  Text(
                                    '${_subtasks.where((s) => s.isCompleted).length}/${_subtasks.length}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          AppColors.secondaryText(brightness),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          for (var i = 0; i < _subtasks.length; i++)
                            _SubtaskRow(
                              subtask: _subtasks[i],
                              onToggle: () {
                                AppHaptics.subtaskToggled();
                                setState(() {
                                  final current = _subtasks[i];
                                  _subtasks[i] = current.copyWith(
                                    isCompleted: !current.isCompleted,
                                  );
                                });
                              },
                              onDelete: () {
                                AppHaptics.selection();
                                setState(() {
                                  _subtasks.removeAt(i);
                                });
                              },
                            ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 6, 10, 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    key: const Key('add_subtask_field'),
                                    controller: _subtaskController,
                                    textCapitalization:
                                        TextCapitalization.sentences,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) => _addSubtask(),
                                    decoration: const InputDecoration(
                                      hintText: 'Add a subtask…',
                                      isDense: true,
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton.filledTonal(
                                  key: const Key('add_subtask_button'),
                                  tooltip: 'Add subtask',
                                  onPressed: _addSubtask,
                                  icon: const Icon(Icons.add_rounded),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DetailWeekdayPill extends StatelessWidget {
  const _DetailWeekdayPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final primary = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? primary : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? primary : AppColors.borderColor(brightness),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected
                ? Theme.of(context).colorScheme.onPrimary
                : AppColors.secondaryText(brightness),
          ),
        ),
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderColor(brightness)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.trailingAction,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 11, 8, 11),
        child: Row(
          children: [
            Icon(icon, size: 19, color: AppColors.secondaryText(brightness)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            if (trailingAction != null)
              trailingAction!
            else
              const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

class _SubtaskRow extends StatelessWidget {
  const _SubtaskRow({
    required this.subtask,
    required this.onToggle,
    required this.onDelete,
  });

  final Subtask subtask;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          Checkbox(
            value: subtask.isCompleted,
            onChanged: (_) => onToggle(),
            shape: const CircleBorder(),
            visualDensity: VisualDensity.compact,
          ),
          Expanded(
            child: GestureDetector(
              onTap: onToggle,
              child: Text(
                subtask.title,
                style: TextStyle(
                  fontSize: 14.5,
                  decoration:
                      subtask.isCompleted ? TextDecoration.lineThrough : null,
                  color: subtask.isCompleted
                      ? AppColors.secondaryText(brightness)
                      : null,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Remove subtask',
            onPressed: onDelete,
            icon: Icon(
              Icons.close_rounded,
              size: 18,
              color: AppColors.mutedText(brightness),
            ),
          ),
        ],
      ),
    );
  }
}
