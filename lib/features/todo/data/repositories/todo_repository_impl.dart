import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:to_do_list_app/core/constants/app_constants.dart';
import 'package:to_do_list_app/features/todo/domain/entities/todo_item.dart';
import 'package:to_do_list_app/features/todo/domain/repositories/todo_repository.dart';

/// Keeps the tasks on this device as one JSON list.
class TodoRepositoryImpl implements TodoRepository {
  const TodoRepositoryImpl();

  @override
  Future<List<ToDoItem>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString(AppConstants.todoListKey);
    if (saved == null) return [];

    final decoded = jsonDecode(saved);
    if (decoded is! List) throw const FormatException('Expected a task list');
    return [
      // An entry that cannot be read must not hide the other tasks.
      for (final entry in decoded)
        if (entry case {'id': final String id, 'title': final String title})
          ToDoItem(id: id, title: title, isCompleted: entry['done'] == true),
    ];
  }

  @override
  Future<void> save(List<ToDoItem> items) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      AppConstants.todoListKey,
      jsonEncode([
        for (final item in items)
          {'id': item.id, 'title': item.title, 'done': item.isCompleted},
      ]),
    );
    if (!saved) throw StateError('The task list was not saved');
  }
}
