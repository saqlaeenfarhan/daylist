import 'package:flutter/material.dart';

import '../../../../domain/models/recurrence_rule.dart';
import '../../../../domain/models/reminder_offset.dart';
import '../../../../domain/models/task_list.dart';
import '../../../../domain/models/task_priority.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/list_icon_registry.dart';
import '../../home/view_models/todo_view_model.dart';

class QuickAddSheet extends StatefulWidget {
  const QuickAddSheet({
    super.key,
    required this.viewModel,
    this.initialDate,
    this.initialListId = TaskList.inboxId,
  });

  final TodoViewModel viewModel;
  final DateTime? initialDate;
  final String initialListId;

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  final _titleController = TextEditingController();
  final _focusNode = FocusNode();

  late DateTime? _dueDate;
  int? _dueHour;
  int? _dueMinute;
  ReminderOffset _reminderOffset = ReminderOffset.none;
  TaskPriority _priority = TaskPriority.none;
  RecurrenceRule _recurrence = RecurrenceRule.none;
  List<int> _customWeekdays = const [];
  late String _listId;

  @override
  void initState() {
    super.initState();
    _dueDate = widget.initialDate;
    _listId = widget.initialListId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  bool get _canSubmit => _titleController.text.trim().isNotEmpty;

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    AppHaptics.subtleConfirm();
    await widget.viewModel.addTask(
      title: title,
      listId: _listId,
      dueDate: _dueDate,
      dueHour: _dueHour,
      dueMinute: _dueMinute,
      priority: _priority,
      recurrence: _recurrence,
      recurrenceWeekdays: _customWeekdays,
      reminderOffset: _reminderOffset,
    );

    if (mounted) {
      Navigator.of(context).pop();
    }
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

  Future<void> _pickTimeAndReminder() async {
    final initial = (_dueHour != null && _dueMinute != null)
        ? TimeOfDay(hour: _dueHour!, minute: _dueMinute!)
        : const TimeOfDay(hour: 9, minute: 0);

    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null) return;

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

  void _cyclePriority() {
    AppHaptics.selection();
    const order = [
      TaskPriority.none,
      TaskPriority.low,
      TaskPriority.medium,
      TaskPriority.high,
    ];
    final nextIndex = (order.indexOf(_priority) + 1) % order.length;
    setState(() => _priority = order[nextIndex]);
  }

  void _cycleRecurrence() {
    AppHaptics.selection();
    const order = [
      RecurrenceRule.none,
      RecurrenceRule.daily,
      RecurrenceRule.weekdays,
      RecurrenceRule.weekly,
      RecurrenceRule.monthly,
      RecurrenceRule.customDays,
    ];
    final nextIndex = (order.indexOf(_recurrence) + 1) % order.length;
    setState(() {
      _recurrence = order[nextIndex];
      if (_recurrence.isRepeating && _dueDate == null) {
        _dueDate = widget.viewModel.today;
      }
      if (_recurrence == RecurrenceRule.customDays && _customWeekdays.isEmpty) {
        _customWeekdays = [(_dueDate ?? widget.viewModel.today).weekday];
      }
    });
  }

  void _toggleCustomWeekday(int weekday) {
    AppHaptics.selection();
    setState(() {
      final updated = Set<int>.of(_customWeekdays);
      if (updated.contains(weekday)) {
        if (updated.length > 1) updated.remove(weekday);
      } else {
        updated.add(weekday);
      }
      _customWeekdays = RecurrenceRule.normalizeWeekdays(updated);
    });
  }

  void _cycleReminder() {
    AppHaptics.selection();
    if (_dueHour == null || _dueMinute == null) {
      _pickTimeAndReminder();
      return;
    }
    const order = [
      ReminderOffset.atTime,
      ReminderOffset.tenMinutes,
      ReminderOffset.thirtyMinutes,
      ReminderOffset.oneHour,
      ReminderOffset.none,
    ];
    final nextIndex = (order.indexOf(_reminderOffset) + 1) % order.length;
    setState(() => _reminderOffset = order[nextIndex]);
  }

  Future<void> _pickList() async {
    AppHaptics.selection();
    final lists = widget.viewModel.lists;
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Text(
                  'Move to list',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.inbox_rounded),
                title: const Text('Inbox'),
                trailing: _listId == TaskList.inboxId
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => Navigator.of(context).pop(TaskList.inboxId),
              ),
              for (final list in lists)
                ListTile(
                  leading: Icon(
                    ListIconRegistry.iconFor(list.iconKey),
                    color: Color(list.colorValue),
                  ),
                  title: Text(list.name),
                  trailing: _listId == list.id
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () => Navigator.of(context).pop(list.id),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected != null) {
      setState(() => _listId = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final today = widget.viewModel.today;
    final tomorrow = today.add(const Duration(days: 1));
    final isToday = _dueDate != null &&
        _dueDate!.year == today.year &&
        _dueDate!.month == today.month &&
        _dueDate!.day == today.day;
    final isTomorrow = _dueDate != null &&
        _dueDate!.year == tomorrow.year &&
        _dueDate!.month == tomorrow.month &&
        _dueDate!.day == tomorrow.day;

    final selectedList = widget.viewModel.listById(_listId);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderColor(brightness),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('quick_add_title_field'),
                controller: _titleController,
                focusNode: _focusNode,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: 'New task…',
                  hintStyle: TextStyle(
                    color: AppColors.mutedText(brightness),
                    fontWeight: FontWeight.w400,
                  ),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 6),
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _QuickChip(
                      label: 'Today',
                      icon: Icons.wb_sunny_outlined,
                      selected: isToday,
                      onTap: () {
                        AppHaptics.selection();
                        setState(() {
                          if (isToday) {
                            _dueDate = null;
                            _dueHour = null;
                            _dueMinute = null;
                            _reminderOffset = ReminderOffset.none;
                          } else {
                            _dueDate = today;
                          }
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _QuickChip(
                      label: 'Tomorrow',
                      icon: Icons.light_mode_outlined,
                      selected: isTomorrow,
                      onTap: () {
                        AppHaptics.selection();
                        setState(() {
                          if (isTomorrow) {
                            _dueDate = null;
                            _dueHour = null;
                            _dueMinute = null;
                            _reminderOffset = ReminderOffset.none;
                          } else {
                            _dueDate = tomorrow;
                          }
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _QuickChip(
                      label: (_dueDate != null && !isToday && !isTomorrow)
                          ? DateFormatters.formatDueDate(_dueDate!, today)
                          : 'Date',
                      icon: Icons.calendar_today_rounded,
                      selected: _dueDate != null && !isToday && !isTomorrow,
                      onTap: _pickDate,
                    ),
                    const SizedBox(width: 8),
                    _QuickChip(
                      label: (_dueHour != null && _dueMinute != null)
                          ? DateFormatters.formatTime(_dueHour!, _dueMinute!)
                          : 'Time',
                      icon: Icons.schedule_rounded,
                      selected: _dueHour != null && _dueMinute != null,
                      onTap: _pickTimeAndReminder,
                      onLongPress: (_dueHour != null)
                          ? () => setState(() {
                                _dueHour = null;
                                _dueMinute = null;
                                _reminderOffset = ReminderOffset.none;
                              })
                          : null,
                    ),
                    if (_dueHour != null && _dueMinute != null) ...[
                      const SizedBox(width: 8),
                      _QuickChip(
                        label: _reminderOffset.isEnabled
                            ? _reminderOffset.label
                            : 'Reminder off',
                        icon: _reminderOffset.isEnabled
                            ? Icons.notifications_active_outlined
                            : Icons.notifications_off_outlined,
                        selected: _reminderOffset.isEnabled,
                        onTap: _cycleReminder,
                      ),
                    ],
                  ],
                ),
              ),
              if (_recurrence == RecurrenceRule.customDays) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final day in RecurrenceRule.singleLetterWeekdays.entries)
                      _WeekdayDotButton(
                        letter: day.value,
                        selected: _customWeekdays.contains(day.key),
                        onTap: () => _toggleCustomWeekday(day.key),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _QuickChip(
                            label: _priority == TaskPriority.none
                                ? 'Priority'
                                : _priority.label,
                            icon: Icons.flag_outlined,
                            selected: _priority != TaskPriority.none,
                            accentColor: _priority != TaskPriority.none
                                ? AppColors.priorityColor(_priority, brightness)
                                : null,
                            onTap: _cyclePriority,
                          ),
                          const SizedBox(width: 8),
                          _QuickChip(
                            label: selectedList?.name ?? 'Inbox',
                            icon: selectedList != null
                                ? ListIconRegistry.iconFor(selectedList.iconKey)
                                : Icons.inbox_rounded,
                            selected: selectedList != null,
                            accentColor: selectedList != null
                                ? Color(selectedList.colorValue)
                                : null,
                            onTap: _pickList,
                          ),
                          const SizedBox(width: 8),
                          _QuickChip(
                            label: _recurrence.isRepeating
                                ? RecurrenceRule.formatSummary(
                                    _recurrence,
                                    _customWeekdays,
                                  )
                                : 'Repeat',
                            icon: Icons.repeat_rounded,
                            selected: _recurrence.isRepeating,
                            onTap: _cycleRecurrence,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    key: const Key('quick_add_submit_button'),
                    onPressed: _canSubmit ? _submit : null,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Add',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekdayDotButton extends StatelessWidget {
  const _WeekdayDotButton({
    required this.letter,
    required this.selected,
    required this.onTap,
  });

  final String letter;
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
        width: 36,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? primary
              : Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? primary : AppColors.borderColor(brightness),
          ),
        ),
        child: Text(
          letter,
          style: TextStyle(
            fontSize: 12.5,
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

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.onLongPress,
    this.accentColor,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final activeColor = accentColor ?? Theme.of(context).colorScheme.primary;
    final fgColor = selected ? activeColor : AppColors.secondaryText(brightness);

    return Material(
      color: selected
          ? activeColor.withValues(alpha: 0.12)
          : Theme.of(context).scaffoldBackgroundColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? activeColor.withValues(alpha: 0.35)
                  : AppColors.borderColor(brightness),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: fgColor),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: fgColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
