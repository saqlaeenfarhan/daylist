import 'package:flutter/material.dart';

import 'data/repositories/todo_repository.dart';
import 'data/services/local_storage_service.dart';
import 'data/services/notification_service.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/home/view_models/todo_view_model.dart';
import 'ui/features/home/views/home_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = LocalStorageService();
  final repository = TodoRepository(storage: storage);
  final notifications = LocalNotificationService();
  final viewModel = TodoViewModel(
    repository: repository,
    notifications: notifications,
  )..load();

  runApp(DaylistApp(viewModel: viewModel));
}

class DaylistApp extends StatelessWidget {
  const DaylistApp({super.key, required this.viewModel});

  final TodoViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        return MaterialApp(
          title: 'Daylist',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: viewModel.themeMode,
          home: HomeShell(viewModel: viewModel),
        );
      },
    );
  }
}
