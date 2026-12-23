import 'package:material_ui/material_ui.dart';
import 'package:to_do_list_app/core/constants/app_constants.dart';
import 'package:to_do_list_app/core/theme/app_theme.dart';
import 'package:to_do_list_app/features/todo/data/repositories/todo_repository_impl.dart';
import 'package:to_do_list_app/features/todo/domain/repositories/todo_repository.dart';
import 'package:to_do_list_app/features/todo/presentation/screens/todo_list_screen.dart';

class ToDoApp extends StatelessWidget {
  const ToDoApp({super.key, this.repository = const TodoRepositoryImpl()});

  final TodoRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: AppConstants.appName,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: ToDoListScreen(repository: repository),
    );
  }
}

void main() {
  runApp(const ToDoApp());
}
