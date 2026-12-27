import 'package:flutter/material.dart';

import '../../../../domain/models/task_list.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/task_actions_helper.dart';
import '../../inbox/views/inbox_view.dart';
import '../../lists/views/lists_view.dart';
import '../../search/views/search_view.dart';
import '../../settings/views/settings_view.dart';
import '../../today/views/today_view.dart';
import '../../upcoming/views/upcoming_view.dart';
import '../view_models/todo_view_model.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.viewModel});

  final TodoViewModel viewModel;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  static const _titles = ['Today', 'Upcoming', 'Inbox', 'Lists'];

  void _openQuickAddForCurrentTab() {
    final today = widget.viewModel.today;
    final DateTime? initialDate = switch (_selectedIndex) {
      0 => today,
      1 => today.add(const Duration(days: 1)),
      _ => null,
    };

    TaskActionsHelper.openQuickAdd(
      context,
      widget.viewModel,
      initialDate: initialDate,
      initialListId: TaskList.inboxId,
    );
  }

  Future<void> _triggerQuickSync() async {
    try {
      final outcome = await widget.viewModel.syncWithGist();
      if (!mounted) return;
      AppHaptics.subtleConfirm();
      final msg = switch (outcome) {
        SyncOutcome.pulled => 'Pulled latest tasks from GitHub Gist',
        SyncOutcome.pushed => 'Pushed tasks to GitHub Gist',
        SyncOutcome.created => 'Created private GitHub Gist backup',
        SyncOutcome.upToDate => 'Already synced',
        SyncOutcome.notConfigured => 'Set up GitHub Gist sync in Settings',
      };
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final todayCount = widget.viewModel.todayBadgeCount;
        final inboxCount = widget.viewModel.inboxTasks.length;
        final syncConfigured = widget.viewModel.syncConfig.isConfigured;

        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[_selectedIndex]),
            actions: [
              if (syncConfigured)
                IconButton(
                  tooltip: widget.viewModel.isSyncing
                      ? 'Syncing…'
                      : 'Sync with GitHub Gist',
                  onPressed:
                      widget.viewModel.isSyncing ? null : _triggerQuickSync,
                  icon: widget.viewModel.isSyncing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          widget.viewModel.lastSyncError != null
                              ? Icons.cloud_off_rounded
                              : Icons.cloud_done_outlined,
                          color: widget.viewModel.lastSyncError != null
                              ? AppColors.overdueColor(brightness)
                              : null,
                        ),
                ),
              IconButton(
                key: const Key('top_search_button'),
                tooltip: 'Search tasks',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SearchView(viewModel: widget.viewModel),
                    ),
                  );
                },
                icon: const Icon(Icons.search_rounded),
              ),
              IconButton(
                key: const Key('top_settings_button'),
                tooltip: 'Settings',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SettingsView(viewModel: widget.viewModel),
                    ),
                  );
                },
                icon: const Icon(Icons.tune_rounded),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: widget.viewModel.isLoading
              ? const Center(child: CircularProgressIndicator())
              : IndexedStack(
                  index: _selectedIndex,
                  children: [
                    TodayView(viewModel: widget.viewModel),
                    UpcomingView(viewModel: widget.viewModel),
                    InboxView(viewModel: widget.viewModel),
                    ListsView(viewModel: widget.viewModel),
                  ],
                ),
          floatingActionButton: FloatingActionButton(
            key: const Key('quick_add_fab'),
            tooltip: 'Add task',
            onPressed: _openQuickAddForCurrentTab,
            child: const Icon(Icons.add_rounded, size: 28),
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.borderColor(brightness)),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                AppHaptics.selection();
                setState(() => _selectedIndex = index);
              },
              destinations: [
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: todayCount > 0,
                    label: Text('$todayCount'),
                    child: const Icon(Icons.wb_sunny_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: todayCount > 0,
                    label: Text('$todayCount'),
                    child: const Icon(Icons.wb_sunny_rounded),
                  ),
                  label: 'Today',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month_rounded),
                  label: 'Upcoming',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: inboxCount > 0,
                    label: Text('$inboxCount'),
                    child: const Icon(Icons.inbox_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: inboxCount > 0,
                    label: Text('$inboxCount'),
                    child: const Icon(Icons.inbox_rounded),
                  ),
                  label: 'Inbox',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.folder_outlined),
                  selectedIcon: Icon(Icons.folder_rounded),
                  label: 'Lists',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
