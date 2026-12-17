import 'package:flutter/material.dart';

import '../../../../domain/models/todo_task.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatters.dart';

class RescheduleSheet extends StatelessWidget {
  const RescheduleSheet({
    super.key,
    required this.task,
    required this.today,
    required this.onSelectDate,
  });

  final TodoTask task;
  final DateTime today;
  final ValueChanged<DateTime?> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final tomorrow = today.add(const Duration(days: 1));
    final nextWeek = today.add(const Duration(days: 7));

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
            const SizedBox(height: 16),
            Text(
              'Reschedule',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              task.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                color: AppColors.secondaryText(brightness),
              ),
            ),
            const SizedBox(height: 14),
            _RescheduleOption(
              icon: Icons.wb_sunny_outlined,
              iconColor: const Color(0xFFF59E0B),
              title: 'Today',
              trailing: DateFormatters.formatDueDate(today, today),
              onTap: () {
                Navigator.of(context).pop();
                onSelectDate(today);
              },
            ),
            _RescheduleOption(
              icon: Icons.light_mode_outlined,
              iconColor: const Color(0xFF2F7CF6),
              title: 'Tomorrow',
              trailing: DateFormatters.formatUpcomingHeader(tomorrow, today)
                  .split(' · ')
                  .last,
              onTap: () {
                Navigator.of(context).pop();
                onSelectDate(tomorrow);
              },
            ),
            _RescheduleOption(
              icon: Icons.next_week_outlined,
              iconColor: const Color(0xFF8B5CF6),
              title: 'Next week',
              trailing: DateFormatters.formatDueDate(nextWeek, today),
              onTap: () {
                Navigator.of(context).pop();
                onSelectDate(nextWeek);
              },
            ),
            _RescheduleOption(
              icon: Icons.calendar_month_outlined,
              iconColor: AppColors.secondaryText(brightness),
              title: 'Pick a date…',
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: task.dueDate ?? today,
                  firstDate: DateTime(today.year - 2),
                  lastDate: DateTime(today.year + 10),
                );
                if (picked != null && context.mounted) {
                  Navigator.of(context).pop();
                  onSelectDate(DateTime(picked.year, picked.month, picked.day));
                }
              },
            ),
            if (task.hasDueDate) ...[
              const Divider(height: 16),
              _RescheduleOption(
                icon: Icons.event_busy_outlined,
                iconColor: AppColors.overdueColor(brightness),
                title: 'Remove due date',
                onTap: () {
                  Navigator.of(context).pop();
                  onSelectDate(null);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RescheduleOption extends StatelessWidget {
  const _RescheduleOption({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.secondaryText(brightness),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
