import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:to_do_list_app/core/constants/app_constants.dart';
import 'package:to_do_list_app/features/todo/domain/entities/todo_item.dart';
import 'package:to_do_list_app/features/todo/domain/repositories/todo_repository.dart';
import 'package:to_do_list_app/features/todo/presentation/widgets/task_card.dart';
import 'package:to_do_list_app/features/todo/presentation/widgets/task_dialog.dart';

class ToDoListScreen extends StatefulWidget {
  const ToDoListScreen({super.key, required this.repository});

  final TodoRepository repository;

  @override
  State<ToDoListScreen> createState() => _ToDoListScreenState();
}

class _ToDoListScreenState extends State<ToDoListScreen> {
  /// `null` until the saved tasks are read.
  List<ToDoItem>? _items;
  bool _loadFailed = false;
  Future<void> _lastSave = Future.value();

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final items = await widget.repository.load();
      if (!mounted) return;
      setState(() {
        _items = List.unmodifiable(items);
        _loadFailed = false;
      });
    } catch (_) {
      // Starting from an empty list would overwrite the saved tasks.
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  void _update(List<ToDoItem> Function(List<ToDoItem> items) change) {
    final next = List<ToDoItem>.unmodifiable(change([...?_items]));
    setState(() => _items = next);
    // One save after another, so an older list never lands last.
    _lastSave = _lastSave.then((_) => _save(next));
  }

  Future<void> _save(List<ToDoItem> items) async {
    try {
      await widget.repository.save(items);
    } catch (_) {
      if (mounted) _showMessage('Your last change could not be saved.');
    }
  }

  Future<void> _addTask() async {
    final title = await showTaskDialog(context);
    if (title == null || !mounted) return;
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    _update((items) => [...items, ToDoItem(id: id, title: title)]);
  }

  Future<void> _editTask(ToDoItem item) async {
    final title = await showTaskDialog(context, initialTitle: item.title);
    if (title == null || !mounted) return;
    _replace(item.id, (current) => current.copyWith(title: title));
  }

  void _toggleTask(ToDoItem item) {
    unawaited(HapticFeedback.selectionClick());
    _replace(
      item.id,
      (current) => current.copyWith(isCompleted: !current.isCompleted),
    );
  }

  void _replace(String id, ToDoItem Function(ToDoItem current) change) {
    _update(
      (items) => [
        for (final item in items) item.id == id ? change(item) : item,
      ],
    );
  }

  void _deleteTask(ToDoItem item) {
    final index = _items?.indexWhere((other) => other.id == item.id) ?? -1;
    if (index < 0) return;
    _update((items) => items..removeAt(index));
    _showMessage(
      'Task deleted',
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () {
          if (!mounted) return;
          _update((items) => items..insert(index.clamp(0, items.length), item));
        },
      ),
    );
  }

  void _showMessage(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: action,
          behavior: SnackBarBehavior.floating,
          // A message with an action stays open by default; keep that only
          // for people who use assistive navigation.
          persist: MediaQuery.accessibleNavigationOf(context),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appName)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppConstants.maxContentWidth,
            ),
            child: switch (items) {
              _ when _loadFailed => _StatusMessage(
                icon: Icons.error_outline,
                title: 'Your tasks could not be opened',
                message: 'They are still on this device. Please try again.',
                onRetry: _load,
              ),
              null => const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading tasks',
                ),
              ),
              [] => const _StatusMessage(
                icon: Icons.checklist_outlined,
                title: 'No tasks yet!',
                message: 'Add a task using the button below',
              ),
              _ => _buildList(items),
            },
          ),
        ),
      ),
      floatingActionButton: items == null || _loadFailed
          ? null
          : FloatingActionButton.extended(
              onPressed: _addTask,
              icon: const Icon(Icons.add),
              label: const Text('Add Task'),
            ),
    );
  }

  Widget _buildList(List<ToDoItem> items) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: items.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (index == 0) return _Progress(items: items);
        final item = items[index - 1];
        return TaskCard(
          key: ValueKey(item.id),
          item: item,
          onToggle: () => _toggleTask(item),
          onEdit: () => _editTask(item),
          onDelete: () => _deleteTask(item),
        );
      },
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.items});

  final List<ToDoItem> items;

  @override
  Widget build(BuildContext context) {
    final done = items.where((item) => item.isCompleted).length;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            '$done of ${items.length} completed',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: done / items.length,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusMessage extends StatelessWidget {
  const _StatusMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      // Scrolls instead of overflowing in landscape or with large text.
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
        child: Column(
          children: [
            Icon(
              icon,
              size: 100,
              color: theme.colorScheme.primary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 24),
              FilledButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ],
        ),
      ),
    );
  }
}
