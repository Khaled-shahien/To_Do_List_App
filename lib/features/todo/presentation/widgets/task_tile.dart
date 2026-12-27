import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:to_do_list_app/core/constants/app_constants.dart';
import 'package:to_do_list_app/features/todo/domain/due_group.dart';
import 'package:to_do_list_app/features/todo/domain/entities/todo_item.dart';

/// `Yesterday`, `Fri, Dec 25`, or `Jan 6, 2027` for another year.
String describeDay(
  BuildContext context,
  DateTime day, {
  required DateTime today,
}) {
  if (day == today) return 'Today';
  if (day == nextDay(today)) return 'Tomorrow';
  if (nextDay(day) == today) return 'Yesterday';
  final format = MaterialLocalizations.of(context);
  return day.year == today.year
      ? format.formatMediumDate(day)
      : format.formatShortDate(day);
}

/// A task: the circle completes it, the rest of the row opens it, and a swipe
/// deletes it.
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.item,
    required this.today,
    required this.isFirst,
    required this.isLast,
    required this.onToggle,
    required this.onOpen,
    required this.onDelete,
  });

  final ToDoItem item;
  final DateTime today;

  /// The place in its group, whose corners are round.
  final bool isFirst;
  final bool isLast;

  final VoidCallback onToggle;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    const corner = Radius.circular(AppConstants.borderRadius);

    final due = item.isCompleted ? null : item.due;
    final isOverdue = due != null && due.isBefore(today);
    // The heading already says "Today" or "Tomorrow".
    final showsDay = due != null && (isOverdue || due.isAfter(nextDay(today)));
    final day = due == null ? '' : describeDay(context, due, today: today);

    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        top: isFirst ? corner : Radius.zero,
        bottom: isLast ? corner : Radius.zero,
      ),
      child: Dismissible(
        key: ValueKey(item.id),
        onDismissed: (_) => onDelete(),
        background: const _DeleteBackground(
          alignment: AlignmentDirectional.centerStart,
        ),
        secondaryBackground: const _DeleteBackground(
          alignment: AlignmentDirectional.centerEnd,
        ),
        child: Material(
          color: colors.surfaceContainerLowest,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: isLast
                  ? null
                  : Border(bottom: BorderSide(color: colors.outlineVariant)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(4, 4, 0, 4),
                  child: Checkbox(
                    value: item.isCompleted,
                    onChanged: (_) => onToggle(),
                    semanticLabel: item.title,
                  ),
                ),
                Expanded(
                  child: Semantics(
                    button: true,
                    label: [
                      'Edit ${item.title}',
                      if (due != null) 'due ${isOverdue ? '$day, late' : day}',
                    ].join(', '),
                    customSemanticsActions: {
                      const CustomSemanticsAction(label: 'Delete'): onDelete,
                    },
                    excludeSemantics: true,
                    onTap: onOpen,
                    child: InkWell(
                      onTap: onOpen,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 56),
                        alignment: AlignmentDirectional.centerStart,
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          4,
                          12,
                          16,
                          12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.title,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: item.isCompleted
                                    ? colors.onSurfaceVariant
                                    : null,
                                decoration: item.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            if (showsDay)
                              Text(
                                day,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: isOverdue
                                      ? colors.error
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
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
      color: colors.errorContainer,
      child: Icon(Icons.delete_outline, color: colors.onErrorContainer),
    );
  }
}
