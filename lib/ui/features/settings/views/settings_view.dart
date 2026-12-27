import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/services/backup_file_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/section_header.dart';
import '../../completed/views/completed_view.dart';
import '../../home/view_models/todo_view_model.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({
    super.key,
    required this.viewModel,
    this.backupFiles = const BackupFileService(),
  });

  final TodoViewModel viewModel;
  final BackupFileService backupFiles;

  Future<void> _exportJsonFile(BuildContext context) async {
    try {
      final json = viewModel.exportBackupJson();
      final shared = await backupFiles.exportJsonFile(json);
      if (!context.mounted) return;
      if (shared) {
        AppHaptics.subtleConfirm();
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File export failed: $e')),
      );
    }
  }

  Future<void> _importJsonFile(BuildContext context) async {
    try {
      final raw = await backupFiles.pickAndReadJsonFile();
      if (raw == null || !context.mounted) return;
      final count = await viewModel.importBackupJson(raw);
      if (!context.mounted) return;
      AppHaptics.subtleConfirm();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Imported $count tasks from file')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not import file: $e')),
      );
    }
  }

  Future<void> _showCopyJsonDialog(BuildContext context) async {
    final json = viewModel.exportBackupJson();
    await Clipboard.setData(ClipboardData(text: json));

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Backup JSON Copied'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your full backup has been copied to the clipboard.',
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
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _showPasteImportDialog(BuildContext context) async {
    final controller = TextEditingController();
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Paste Backup JSON'),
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
                      hintText:
                          '{"app": "Daylist", "lists": [...], "tasks": [...]}',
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

  Future<void> _showGistSetupDialog(BuildContext context) async {
    final tokenController = TextEditingController(
      text: viewModel.syncConfig.token,
    );
    final gistIdController = TextEditingController(
      text: viewModel.syncConfig.gistId,
    );
    String? errorText;
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('GitHub Gist Sync'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Syncs your tasks across iPhone and Android using a private Gist in your own GitHub account.\n\n'
                      '1. On GitHub → Settings → Developer settings → Personal access tokens → Tokens (classic) → Generate new token with only the "gist" scope checked.\n'
                      '2. Paste the same token on both phones — Daylist auto-finds your private sync Gist.',
                      style: TextStyle(fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      key: const Key('gist_token_field'),
                      controller: tokenController,
                      obscureText: true,
                      enableSuggestions: false,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'GitHub Token (gist scope)',
                        hintText: 'ghp_… or github_pat_…',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('gist_id_field'),
                      controller: gistIdController,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Gist ID (optional)',
                        hintText: 'Leave blank to auto-find or create',
                      ),
                    ),
                    if (errorText != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorText!,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.overdueColor(
                            Theme.of(context).brightness,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                key: const Key('connect_gist_button'),
                onPressed: isSaving
                    ? null
                    : () async {
                        setState(() {
                          isSaving = true;
                          errorText = null;
                        });
                        try {
                          final outcome = await viewModel.configureAndSyncGist(
                            token: tokenController.text,
                            gistId: gistIdController.text,
                          );
                          if (!context.mounted) return;
                          AppHaptics.subtleConfirm();
                          Navigator.of(context).pop();
                          final msg = switch (outcome) {
                            SyncOutcome.created =>
                              'Connected! Created private GitHub Gist.',
                            SyncOutcome.pulled =>
                              'Connected & synced latest tasks from Gist.',
                            SyncOutcome.pushed =>
                              'Connected & uploaded tasks to Gist.',
                            SyncOutcome.upToDate =>
                              'Connected — already up to date.',
                            SyncOutcome.notConfigured => 'Not configured.',
                          };
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(msg)),
                          );
                        } catch (e) {
                          setState(() {
                            isSaving = false;
                            errorText = '$e';
                          });
                        }
                      },
                child: isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Connect & Sync'),
              ),
            ],
          );
        },
      ),
    );
    tokenController.dispose();
    gistIdController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final syncConfig = viewModel.syncConfig;
        final isConnected = syncConfig.isConfigured;
        final lastSynced = syncConfig.lastSyncedAt;

        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                children: [
                  const SectionHeader(title: 'CLOUD SYNC (IPHONE ↔ ANDROID)'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isConnected
                                    ? Icons.cloud_done_outlined
                                    : Icons.cloud_outlined,
                                color: isConnected
                                    ? Theme.of(context).colorScheme.primary
                                    : AppColors.secondaryText(brightness),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Private GitHub Gist Sync',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isConnected
                                          ? (lastSynced != null
                                              ? 'Last synced ${DateFormatters.formatCompletedTimestamp(lastSynced.toLocal(), viewModel.today)}'
                                              : 'Connected · Auto-sync enabled')
                                          : 'Sync tasks privately across your devices using your GitHub account.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color:
                                            AppColors.secondaryText(brightness),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (viewModel.lastSyncError != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              viewModel.lastSyncError!,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.overdueColor(brightness),
                              ),
                            ),
                          ],
                          if (isConnected && syncConfig.hasGistId) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Gist ID: ${syncConfig.gistId}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 11.5,
                                      color: AppColors.mutedText(brightness),
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: syncConfig.gistId),
                                    );
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Gist ID copied'),
                                      ),
                                    );
                                  },
                                  child: const Text('Copy ID'),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (!isConnected)
                                FilledButton.icon(
                                  key: const Key('setup_gist_sync_button'),
                                  onPressed: () =>
                                      _showGistSetupDialog(context),
                                  icon: const Icon(Icons.link_rounded,
                                      size: 18),
                                  label: const Text('Connect GitHub Gist'),
                                )
                              else ...[
                                FilledButton.icon(
                                  onPressed: viewModel.isSyncing
                                      ? null
                                      : () async {
                                          try {
                                            final outcome =
                                                await viewModel.syncWithGist();
                                            if (!context.mounted) return;
                                            AppHaptics.subtleConfirm();
                                            final msg = switch (outcome) {
                                              SyncOutcome.pulled =>
                                                'Pulled latest changes from Gist',
                                              SyncOutcome.pushed =>
                                                'Pushed local changes to Gist',
                                              SyncOutcome.created =>
                                                'Created private Gist backup',
                                              SyncOutcome.upToDate =>
                                                'Already up to date',
                                              SyncOutcome.notConfigured =>
                                                'Not configured',
                                            };
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(content: Text(msg)),
                                            );
                                          } catch (e) {
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(content: Text('$e')),
                                            );
                                          }
                                        },
                                  icon: viewModel.isSyncing
                                      ? const SizedBox(
                                          width: 15,
                                          height: 15,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.sync_rounded,
                                          size: 18),
                                  label: const Text('Sync Now'),
                                ),
                                OutlinedButton(
                                  onPressed: viewModel.isSyncing
                                      ? null
                                      : () async {
                                          try {
                                            await viewModel.forcePushToGist();
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'Uploaded this device to Gist',
                                                ),
                                              ),
                                            );
                                          } catch (e) {
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(content: Text('$e')),
                                            );
                                          }
                                        },
                                  child: const Text('Push'),
                                ),
                                OutlinedButton(
                                  onPressed: viewModel.isSyncing
                                      ? null
                                      : () async {
                                          try {
                                            final n = await viewModel
                                                .forcePullFromGist();
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Pulled $n tasks from Gist',
                                                ),
                                              ),
                                            );
                                          } catch (e) {
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(content: Text('$e')),
                                            );
                                          }
                                        },
                                  child: const Text('Pull'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      _showGistSetupDialog(context),
                                  child: const Text('Edit'),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    await viewModel.disconnectGistSync();
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Disconnected Gist sync'),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    'Disconnect',
                                    style: TextStyle(
                                      color: AppColors.overdueColor(brightness),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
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
                                AppHaptics.selection();
                                viewModel.setThemeMode(selection.first);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (viewModel.homeWidgetSupported) ...[
                    const SectionHeader(title: 'HOME SCREEN WIDGET'),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.widgets_outlined),
                        title: const Text(
                          'Today Home Screen Widget',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'Pin a live Daylist Today card to your Android home screen.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.secondaryText(brightness),
                          ),
                        ),
                        trailing: FilledButton.tonal(
                          onPressed: () async {
                            AppHaptics.selection();
                            final supported =
                                await viewModel.canPinHomeWidget();
                            if (supported) {
                              await viewModel.requestPinHomeWidget();
                            } else if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Long-press your home screen → Widgets → Daylist to add it.',
                                  ),
                                ),
                              );
                            }
                          },
                          child: const Text('Add'),
                        ),
                      ),
                    ),
                  ],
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
                            'Export Backup File (.json)',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          subtitle: Text(
                            'Save or share a portable .json file via Files / Drive / AirDrop',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.secondaryText(brightness),
                            ),
                          ),
                          trailing: IconButton(
                            tooltip: 'Copy JSON to clipboard',
                            icon: const Icon(Icons.copy_rounded, size: 19),
                            onPressed: () => _showCopyJsonDialog(context),
                          ),
                          onTap: () => _exportJsonFile(context),
                        ),
                        const Divider(indent: 54),
                        ListTile(
                          leading: const Icon(Icons.file_open_outlined),
                          title: const Text(
                            'Import Backup File (.json)',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          subtitle: Text(
                            'Pick a .json backup file from your device',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.secondaryText(brightness),
                            ),
                          ),
                          trailing: IconButton(
                            tooltip: 'Paste JSON text',
                            icon: const Icon(Icons.content_paste_rounded,
                                size: 19),
                            onPressed: () => _showPasteImportDialog(context),
                          ),
                          onTap: () => _importJsonFile(context),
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
