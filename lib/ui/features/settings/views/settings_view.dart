import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_header.dart';
import '../../completed/views/completed_view.dart';
import '../../home/view_models/todo_view_model.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key, required this.viewModel});

  final TodoViewModel viewModel;

  Future<void> _showExportDialog(BuildContext context) async {
    final json = viewModel.exportBackupJson();
    await Clipboard.setData(ClipboardData(text: json));

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Backup JSON Exported'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your full backup has been copied to the clipboard. Save it in a notes app or .json file.',
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.borderColor(
                        Theme.of(context).brightness,
                      ),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      json,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: json));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Backup JSON copied')),
                );
              }
            },
            child: const Text('Copy again'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _showImportDialog(BuildContext context) async {
    final controller = TextEditingController();
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Import Backup JSON'),
            content: SizedBox(
              width: 480,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Paste a Daylist backup JSON below. Importing replaces your current lists and tasks.',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('import_json_field'),
                    controller: controller,
                    maxLines: 8,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                    decoration: InputDecoration(
                      hintText: '{"app": "Daylist", "lists": [...], "tasks": [...]}',
                      errorText: errorText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () async {
                      final data = await Clipboard.getData('text/plain');
                      if (data?.text != null) {
                        controller.text = data!.text!;
                        setState(() => errorText = null);
                      }
                    },
                    icon: const Icon(Icons.content_paste_rounded, size: 17),
                    label: const Text('Paste from clipboard'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                key: const Key('confirm_import_button'),
                onPressed: () async {
                  try {
                    final count =
                        await viewModel.importBackupJson(controller.text);
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Imported $count tasks successfully'),
                        ),
                      );
                    }
                  } catch (e) {
                    setState(() {
                      errorText = 'Invalid backup JSON: $e';
                    });
                  }
                },
                child: const Text('Import'),
              ),
            ],
          );
        },
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  const SectionHeader(title: 'APPEARANCE'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Theme',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<ThemeMode>(
                              segments: const [
                                ButtonSegment(
                                  value: ThemeMode.system,
                                  label: Text('System'),
                                  icon: Icon(Icons.brightness_auto_rounded,
                                      size: 18),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.light,
                                  label: Text('Light'),
                                  icon: Icon(Icons.light_mode_outlined,
                                      size: 18),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.dark,
                                  label: Text('Dark'),
                                  icon: Icon(Icons.dark_mode_outlined,
                                      size: 18),
                                ),
                              ],
                              selected: {viewModel.themeMode},
                              onSelectionChanged: (selection) {
                                viewModel.setThemeMode(selection.first);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SectionHeader(title: 'REMINDERS'),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.notifications_none_rounded),
                      title: const Text(
                        'Local Task Reminders',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        viewModel.notificationsSupported
                            ? 'Scheduled automatically when a task has a due time and reminder set.'
                            : 'Local push notifications run on Android, iOS, and desktop builds.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.secondaryText(brightness),
                        ),
                      ),
                      trailing: viewModel.notificationsSupported
                          ? TextButton(
                              onPressed: () async {
                                final granted = await viewModel
                                    .requestNotificationPermissions();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      granted
                                          ? 'Notification permissions enabled'
                                          : 'Enable notifications in system settings',
                                    ),
                                  ),
                                );
                              },
                              child: const Text('Allow'),
                            )
                          : null,
                    ),
                  ),
                  const SectionHeader(title: 'ARCHIVE & BACKUP'),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading:
                              const Icon(Icons.check_circle_outline_rounded),
                          title: const Text(
                            'Completed Tasks Log',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${viewModel.completedTasks.length}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.secondaryText(brightness),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.chevron_right_rounded),
                            ],
                          ),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    CompletedView(viewModel: viewModel),
                              ),
                            );
                          },
                        ),
                        const Divider(indent: 54),
                        ListTile(
                          leading: const Icon(Icons.ios_share_rounded),
                          title: const Text(
                            'Export Backup (JSON)',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          subtitle: Text(
                            'Copy all lists and tasks as portable JSON',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.secondaryText(brightness),
                            ),
                          ),
                          onTap: () => _showExportDialog(context),
                        ),
                        const Divider(indent: 54),
                        ListTile(
                          leading: const Icon(Icons.file_download_outlined),
                          title: const Text(
                            'Import Backup (JSON)',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          subtitle: Text(
                            'Restore lists and tasks from exported JSON',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.secondaryText(brightness),
                            ),
                          ),
                          onTap: () => _showImportDialog(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
