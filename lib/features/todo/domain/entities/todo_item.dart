/// One task. Immutable: changes go through [copyWith].
class ToDoItem {
  const ToDoItem({
    required this.id,
    required this.title,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final bool isCompleted;

  ToDoItem copyWith({String? title, bool? isCompleted}) => ToDoItem(
    id: id,
    title: title ?? this.title,
    isCompleted: isCompleted ?? this.isCompleted,
  );

  @override
  bool operator ==(Object other) =>
      other is ToDoItem &&
      other.id == id &&
      other.title == title &&
      other.isCompleted == isCompleted;

  @override
  int get hashCode => Object.hash(id, title, isCompleted);
}
