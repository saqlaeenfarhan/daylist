import 'package:flutter/material.dart';

import '../../../../domain/models/task_list.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/list_icon_registry.dart';
import '../../../core/widgets/section_header.dart';
import '../../completed/views/completed_view.dart';
import '../../home/view_models/todo_view_model.dart';
import 'list_detail_view.dart';

class ListsView extends StatelessWidget {
  const ListsView({super.key, required this.viewModel});

  final TodoViewModel viewModel;

  Future<void> _openListEditor(BuildContext context, {TaskList? existing}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ListEditorSheet(
        viewModel: viewModel,
        existing: existing,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final lists = viewModel.lists;
    final completedCount = viewModel.completedTasks.length;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            SectionHeader(
              title: 'MY LISTS',
              count: lists.length,
              actionLabel: '+ New List',
              onAction: () => _openListEditor(context),
            ),
            if (lists.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'Create custom lists like Work, Personal, or Errands to organize your tasks.',
                    style: TextStyle(
                      color: AppColors.secondaryText(brightness),
                      height: 1.4,
                    ),
                  ),
                ),
              )
            else
              for (final list in lists)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ListDetailView(
                              viewModel: viewModel,
                              listId: list.id,
                            ),
                          ),
                        );
                      },
                      onLongPress: () =>
                          _openListEditor(context, existing: list),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.borderColor(brightness),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Color(list.colorValue)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                ListIconRegistry.iconFor(list.iconKey),
                                size: 20,
                                color: Color(list.colorValue),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                list.name,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              '${viewModel.activeCountForList(list.id)}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.secondaryText(brightness),
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'Edit list',
                              icon: Icon(
                                Icons.more_horiz_rounded,
                                size: 20,
                                color: AppColors.mutedText(brightness),
                              ),
                              onPressed: () =>
                                  _openListEditor(context, existing: list),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            const SectionHeader(title: 'ARCHIVE'),
            Material(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CompletedView(viewModel: viewModel),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.borderColor(brightness),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: (brightness == Brightness.dark
                                  ? AppColors.successDark
                                  : AppColors.successLight)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.check_circle_outline_rounded,
                          size: 20,
                          color: brightness == Brightness.dark
                              ? AppColors.successDark
                              : AppColors.successLight,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text(
                          'Completed',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '$completedCount',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.secondaryText(brightness),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: AppColors.mutedText(brightness),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListEditorSheet extends StatefulWidget {
  const _ListEditorSheet({
    required this.viewModel,
    this.existing,
  });

  final TodoViewModel viewModel;
  final TaskList? existing;

  @override
  State<_ListEditorSheet> createState() => _ListEditorSheetState();
}

class _ListEditorSheetState extends State<_ListEditorSheet> {
  late final TextEditingController _nameController;
  late int _colorValue;
  late String _iconKey;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _colorValue =
        widget.existing?.colorValue ?? ListIconRegistry.palette.first;
    _iconKey = widget.existing?.iconKey ?? 'list';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) return;

    if (_isEditing) {
      await widget.viewModel.updateList(
        widget.existing!.copyWith(
          name: trimmed,
          colorValue: _colorValue,
          iconKey: _iconKey,
        ),
      );
    } else {
      await widget.viewModel.addList(
        name: trimmed,
        colorValue: _colorValue,
        iconKey: _iconKey,
      );
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _confirmDelete() async {
    final list = widget.existing;
    if (list == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete "${list.name}"?'),
        content: const Text(
          'Tasks inside this list will be moved safely to your Inbox.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.viewModel.deleteList(list.id);
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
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
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    _isEditing ? 'Edit List' : 'New List',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const Spacer(),
                  if (_isEditing)
                    IconButton(
                      tooltip: 'Delete list',
                      onPressed: _confirmDelete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.overdueColor(brightness),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameController,
                autofocus: !_isEditing,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _save(),
                decoration: const InputDecoration(
                  hintText: 'List name (e.g., Errands, Fitness)',
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Color',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondaryText(brightness),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final colorVal in ListIconRegistry.palette)
                    GestureDetector(
                      onTap: () => setState(() => _colorValue = colorVal),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Color(colorVal),
                          shape: BoxShape.circle,
                          border: _colorValue == colorVal
                              ? Border.all(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                  width: 2.5,
                                )
                              : null,
                        ),
                        child: _colorValue == colorVal
                            ? const Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Icon',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondaryText(brightness),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in ListIconRegistry.icons.entries)
                    InkWell(
                      onTap: () => setState(() => _iconKey = entry.key),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _iconKey == entry.key
                              ? Color(_colorValue).withValues(alpha: 0.16)
                              : Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _iconKey == entry.key
                                ? Color(_colorValue)
                                : AppColors.borderColor(brightness),
                          ),
                        ),
                        child: Icon(
                          entry.value,
                          size: 20,
                          color: _iconKey == entry.key
                              ? Color(_colorValue)
                              : AppColors.secondaryText(brightness),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed:
                      _nameController.text.trim().isNotEmpty ? _save : null,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(_isEditing ? 'Save Changes' : 'Create List'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
