import 'package:material_ui/material_ui.dart';
import 'package:to_do_list_app/core/constants/app_constants.dart';
import 'package:to_do_list_app/core/theme/app_theme.dart';
import 'package:to_do_list_app/features/todo/data/repositories/todo_repository_impl.dart';
import 'package:to_do_list_app/features/todo/domain/repositories/todo_repository.dart';
import 'package:to_do_list_app/features/todo/presentation/screens/todo_list_screen.dart';

class ToDoApp extends StatelessWidget {
  const ToDoApp({
    super.key,
    this.repository = const TodoRepositoryImpl(),
    this.now = DateTime.now,
  });

  final TodoRepository repository;

  /// Replaced in tests to choose the day.
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: AppConstants.appName,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    home: ToDoListScreen(repository: repository, now: now),
  );
}

void main() => runApp(const ToDoApp());
