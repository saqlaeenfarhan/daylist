import 'package:daylist/data/repositories/todo_repository.dart';
import 'package:daylist/data/services/local_storage_service.dart';
import 'package:daylist/data/services/notification_service.dart';
import 'package:daylist/main.dart';
import 'package:daylist/ui/features/home/view_models/todo_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 17, 13, 30);

  Future<TodoViewModel> buildViewModel() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final vm = TodoViewModel(
      repository: TodoRepository(
        storage: LocalStorageService(preferences: prefs),
      ),
      notifications: const NoOpNotificationService(),
      clock: () => fixedNow,
    );
    await vm.load();
    return vm;
  }

  testWidgets('launches on Today, expands inline subtasks, and Quick-Add works',
      (WidgetTester tester) async {
    final vm = await buildViewModel();

    await tester.pumpWidget(DaylistApp(viewModel: vm));
    await tester.pumpAndSettle();

    // Launches directly to Today with Overdue helper & seeded tasks
    expect(find.text('OVERDUE'), findsOneWidget);
    expect(find.text('Reschedule all to Today'), findsOneWidget);
    expect(find.text('Plan weekly sprint priorities'), findsOneWidget);

    // Inline expand subtasks right on Today card and toggle one
    expect(find.text('1/3'), findsOneWidget);
    await tester.tap(find.byKey(const Key('expand_subtasks_seed_today_subtasks')));
    await tester.pumpAndSettle();
    expect(find.text('Confirm design handoff items'), findsOneWidget);

    await tester.tap(find.text('Confirm design handoff items'));
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);

    // One-tap reschedule all overdue to Today
    await tester.tap(find.text('Reschedule all to Today'));
    await tester.pumpAndSettle();
    expect(find.text('OVERDUE'), findsNothing);

    // Open Quick-Add bottom sheet and create a new task
    await tester.tap(find.byKey(const Key('quick_add_fab')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('quick_add_title_field')),
      'Buy fresh espresso beans',
    );
    await tester.tap(find.byKey(const Key('quick_add_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('Buy fresh espresso beans'), findsOneWidget);
  });

  testWidgets('navigates across bottom tabs, Settings, and searches subtasks',
      (WidgetTester tester) async {
    final vm = await buildViewModel();

    await tester.pumpWidget(DaylistApp(viewModel: vm));
    await tester.pumpAndSettle();

    // Navigate to Upcoming
    await tester.tap(find.text('Upcoming'));
    await tester.pumpAndSettle();
    expect(find.text('Pick up groceries for the weekend'), findsOneWidget);

    // Navigate to Inbox
    await tester.tap(find.text('Inbox'));
    await tester.pumpAndSettle();
    expect(
      find.text('Try swiping right to reschedule or left to delete'),
      findsOneWidget,
    );

    // Navigate to Lists
    await tester.tap(find.text('Lists'));
    await tester.pumpAndSettle();
    expect(find.text('Personal'), findsOneWidget);
    expect(find.text('Work'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);

    // Open Settings and verify Cloud Sync + File Backup entries render
    await tester.tap(find.byKey(const Key('top_settings_button')));
    await tester.pumpAndSettle();
    expect(find.text('Private GitHub Gist Sync'), findsOneWidget);
    expect(find.text('Export Backup File (.json)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Open Search and find a task via its subtask text
    await tester.tap(find.byKey(const Key('top_search_button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('search_input_field')),
      'Coffee beans',
    );
    await tester.pumpAndSettle();

    expect(find.text('Pick up groceries for the weekend'), findsOneWidget);
  });
}
