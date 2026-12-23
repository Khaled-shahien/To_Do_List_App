import 'package:material_ui/material_ui.dart';
import 'package:to_do_list_app/core/constants/app_constants.dart';
import 'package:to_do_list_app/features/todo/domain/entities/todo_item.dart';

/// A task row: tap to complete, swipe or use the buttons to delete and edit.
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.item,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final ToDoItem item;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppConstants.borderRadius),
      side: BorderSide(color: colors.outlineVariant),
    );

    return Dismissible(
      key: ValueKey(item.id),
      onDismissed: (_) => onDelete(),
      background: _DeleteBackground(
        alignment: AlignmentDirectional.centerStart,
      ),
      secondaryBackground: _DeleteBackground(
        alignment: AlignmentDirectional.centerEnd,
      ),
      child: Card(
        margin: EdgeInsets.zero,
        shape: shape,
        elevation: item.isCompleted ? 0 : 1,
        clipBehavior: Clip.antiAlias,
        child: CheckboxListTile(
          value: item.isCompleted,
          onChanged: (_) => onToggle(),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: const EdgeInsetsDirectional.only(start: 8, end: 4),
          title: Text(
            item.title,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: item.isCompleted
                  ? colors.onSurfaceVariant
                  : colors.onSurface,
              decoration: item.isCompleted ? TextDecoration.lineThrough : null,
              decorationColor: colors.onSurfaceVariant,
            ),
          ),
          secondary: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: onEdit,
                tooltip: 'Edit task',
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                onPressed: onDelete,
                tooltip: 'Delete task',
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground({required this.alignment});

  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(AppConstants.borderRadius),
      ),
      child: Icon(Icons.delete_outline, color: colors.onErrorContainer),
    );
  }
}
