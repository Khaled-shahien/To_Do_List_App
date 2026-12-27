import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:to_do_list_app/core/constants/app_constants.dart';
import 'package:to_do_list_app/features/todo/domain/due_group.dart';
import 'package:to_do_list_app/features/todo/domain/entities/todo_item.dart';
import 'package:to_do_list_app/features/todo/domain/repositories/todo_repository.dart';

/// Keeps the tasks on this device as one JSON list.
///
/// Version 1.0 wrote `id`, `title` and `done`. Version 1.1 adds `due`, a day
/// like `2026-12-27`, only for tasks that have one, so both can read each
/// other's list.
class TodoRepositoryImpl implements TodoRepository {
  const TodoRepositoryImpl();

  @override
  Future<List<ToDoItem>> load() async {
    final entries = _entries(await SharedPreferences.getInstance());
    // An entry that cannot be read must not hide the other tasks.
    return [for (final entry in entries) ?_read(entry)];
  }

  @override
  Future<void> save(List<ToDoItem> items) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      AppConstants.todoListKey,
      jsonEncode([
        for (final item in items) _write(item),
        // Nor may it be lost because the others were changed.
        for (final entry in _entries(preferences))
          if (_read(entry) == null) entry,
      ]),
    );
    if (!saved) throw StateError('The task list was not saved');
  }

  static List<Object?> _entries(SharedPreferences preferences) {
    final saved = preferences.getString(AppConstants.todoListKey);
    if (saved == null) return const [];
    final decoded = jsonDecode(saved);
    if (decoded is! List) throw const FormatException('Expected a task list');
    return decoded;
  }

  static ToDoItem? _read(Object? entry) => switch (entry) {
    {'id': final String id, 'title': final String title} => ToDoItem(
      id: id,
      title: title,
      isCompleted: entry['done'] == true,
      due: _readDay(entry['due']),
    ),
    _ => null,
  };

  static Map<String, Object?> _write(ToDoItem item) => {
    'id': item.id,
    'title': item.title,
    'done': item.isCompleted,
    'due': ?item.due?.toIso8601String().substring(0, 10),
  };

  static DateTime? _readDay(Object? day) {
    final read = day is String ? DateTime.tryParse(day) : null;
    return read == null ? null : dayOf(read);
  }
}
