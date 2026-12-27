import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:to_do_list_app/core/constants/app_constants.dart';
import 'package:to_do_list_app/features/todo/domain/due_group.dart';
import 'package:to_do_list_app/features/todo/domain/entities/todo_item.dart';
import 'package:to_do_list_app/features/todo/presentation/widgets/task_tile.dart';

typedef SaveTask = void Function(String title, DateTime? due);

/// The title and the day of a task. For a new task it stays open after each
/// one, so that several can be written down in a row.
class TaskSheet extends StatefulWidget {
  const TaskSheet({
    super.key,
    required this.today,
    required this.onSave,
    this.item,
    this.onDelete,
    this.onGone,
  });

  /// Completes when the sheet has left the screen.
  static Future<void> show(
    BuildContext context, {
    required ValueListenable<DateTime> today,
    required SaveTask onSave,
    ToDoItem? item,
    VoidCallback? onDelete,
  }) {
    final gone = Completer<void>();
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        // A drag would close it without asking about what was typed.
        enableDrag: false,
        builder: (_) => ValueListenableBuilder(
          valueListenable: today,
          builder: (_, today, _) => TaskSheet(
            today: today,
            onSave: onSave,
            item: item,
            onDelete: onDelete,
            onGone: gone.complete,
          ),
        ),
      ),
    );
    return gone.future;
  }

  final DateTime today;
  final SaveTask onSave;

  /// The task to edit, or `null` for new ones.
  final ToDoItem? item;
  final VoidCallback? onDelete;
  final VoidCallback? onGone;

  @override
  State<TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends State<TaskSheet> {
  late final _controller = TextEditingController(text: widget.item?.title);
  late DateTime? _due = widget.item?.due;
  String? _lastAdded;

  bool get _isNew => widget.item == null;
  String get _title => _controller.text.trim();

  bool get _hasChanges => switch (widget.item) {
    null => _title.isNotEmpty,
    final item => _title != item.title || _due != item.due,
  };

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    widget.onGone?.call();
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title;
    if (title.isEmpty) return;
    widget.onSave(title, _due);
    if (_isNew) {
      // The day stays, for the next task of the same day.
      _lastAdded = title;
      _controller.clear();
    } else {
      Navigator.of(context).pop();
    }
  }

  void _delete() {
    Navigator.of(context).pop();
    widget.onDelete?.call();
  }

  Future<void> _pickDay() async {
    final today = widget.today;
    final due = _due;
    final picked = await showDatePicker(
      context: context,
      initialDate: due ?? today,
      firstDate: due != null && due.isBefore(today) ? due : today,
      lastDate: DateTime(today.year + 10, 12, 31),
    );
    if (picked != null && mounted) setState(() => _due = dayOf(picked));
  }

  Future<void> _askToDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_isNew ? 'Discard this task?' : 'Discard your changes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if ((discard ?? false) && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final insets = MediaQuery.viewInsetsOf(context);

    return PopScope<void>(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_askToDiscard());
      },
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + insets.bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        _isNew ? 'New task' : 'Edit task',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                  ),
                  if (widget.onDelete != null)
                    IconButton(
                      onPressed: _delete,
                      tooltip: 'Delete task',
                      icon: const Icon(Icons.delete_outline),
                    ),
                  const CloseButton(),
                ],
              ),
              const SizedBox(height: 8),
              CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.enter): _submit,
                },
                child: TextField(
                  controller: _controller,
                  autofocus: _isNew,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: AppConstants.maxTaskLength,
                  buildCounter: _counter,
                  keyboardType: TextInputType.text,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(
                      RegExp(r'\s*\n\s*'),
                      replacementString: ' ',
                    ),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Task',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                  ),
                  // Keeps the keyboard open for the next task.
                  onEditingComplete: _submit,
                ),
              ),
              const SizedBox(height: 12),
              _days(context),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _confirmation(theme)),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _title.isEmpty ? null : _submit,
                    child: Text(_isNew ? 'Add' : 'Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Shown only when the end is near.
  Widget? _counter(
    BuildContext context, {
    required int currentLength,
    required int? maxLength,
    required bool isFocused,
  }) => maxLength == null || currentLength < maxLength - 40
      ? null
      : Text('$currentLength of $maxLength characters');

  Widget _days(BuildContext context) {
    final today = widget.today;
    final tomorrow = nextDay(today);
    final due = _due;
    final isOther = due != null && due != today && due != tomorrow;

    Widget day(String text, DateTime? value) => ChoiceChip(
      label: Text(text),
      selected: due == value,
      onSelected: (_) => setState(() => _due = value),
    );

    return Wrap(
      spacing: 8,
      children: [
        day('No date', null),
        day('Today', today),
        day('Tomorrow', tomorrow),
        ChoiceChip(
          avatar: isOther ? null : const Icon(Icons.calendar_today_outlined),
          label: Text(
            isOther ? describeDay(context, due, today: today) : 'Pick a day',
          ),
          selected: isOther,
          onSelected: (_) => unawaited(_pickDay()),
        ),
      ],
    );
  }

  Widget _confirmation(ThemeData theme) {
    final added = _lastAdded;
    if (added == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Text(
        'Added “$added”',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
