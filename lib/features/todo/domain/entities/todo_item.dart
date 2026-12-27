/// One task. Immutable: changes make a new one.
class ToDoItem {
  const ToDoItem({
    required this.id,
    required this.title,
    this.isCompleted = false,
    this.due,
  });

  final String id;
  final String title;
  final bool isCompleted;

  /// The day the task is due, at midnight, or `null` when it has no date.
  final DateTime? due;

  ToDoItem toggled() =>
      ToDoItem(id: id, title: title, isCompleted: !isCompleted, due: due);

  ToDoItem edited({required String title, required DateTime? due}) =>
      ToDoItem(id: id, title: title, isCompleted: isCompleted, due: due);

  @override
  bool operator ==(Object other) =>
      other is ToDoItem &&
      other.id == id &&
      other.title == title &&
      other.isCompleted == isCompleted &&
      other.due == due;

  @override
  int get hashCode => Object.hash(id, title, isCompleted, due);
}
