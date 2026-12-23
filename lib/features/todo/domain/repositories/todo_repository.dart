import 'package:to_do_list_app/features/todo/domain/entities/todo_item.dart';

/// Where the task list is kept between launches.
abstract class TodoRepository {
  /// The saved tasks, in the order they were saved.
  Future<List<ToDoItem>> load();

  /// Replaces the saved tasks with [items].
  Future<void> save(List<ToDoItem> items);
}
