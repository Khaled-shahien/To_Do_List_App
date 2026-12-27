import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:to_do_list_app/core/constants/app_constants.dart';
import 'package:to_do_list_app/features/todo/domain/due_group.dart';
import 'package:to_do_list_app/features/todo/domain/entities/todo_item.dart';
import 'package:to_do_list_app/features/todo/domain/repositories/todo_repository.dart';
import 'package:to_do_list_app/features/todo/presentation/widgets/status_message.dart';
import 'package:to_do_list_app/features/todo/presentation/widgets/task_sheet.dart';
import 'package:to_do_list_app/features/todo/presentation/widgets/task_tile.dart';

class ToDoListScreen extends StatefulWidget {
  const ToDoListScreen({
    super.key,
    required this.repository,
    this.now = DateTime.now,
  });

  final TodoRepository repository;
  final DateTime Function() now;

  @override
  State<ToDoListScreen> createState() => _ToDoListScreenState();
}

class _ToDoListScreenState extends State<ToDoListScreen> {
  /// `null` until the saved tasks are read.
  List<ToDoItem>? _items;
  bool _loadFailed = false;
  Future<void> _lastSave = Future.value();

  /// Also moves on in a sheet that is open.
  late final _today = ValueNotifier(dayOf(widget.now()));
  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;

  /// Tasks that were just ticked or unticked and have not moved yet.
  final Set<String> _settling = {};
  Timer? _settle;

  /// What the message on screen can bring back, with the place it had.
  final List<(int, ToDoItem)> _deleted = [];

  /// The newest message at the bottom.
  Object? _message;
  bool _saveFailed = false;

  /// From opening a sheet until it is gone from the screen.
  bool _hasSheet = false;

  bool _showCompleted = true;

  @override
  void initState() {
    super.initState();
    // The clock of an app that is asleep stands still.
    _lifecycle = AppLifecycleListener(onResume: _checkDay);
    _checkDay();
    unawaited(_load());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _midnight?.cancel();
    _settle?.cancel();
    _today.dispose();
    super.dispose();
  }

  void _checkDay() {
    final now = widget.now();
    setState(() => _today.value = dayOf(now));
    _midnight?.cancel();
    // Not 24 hours after the last one: some days are shorter or longer.
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(midnight.difference(now), _checkDay);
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
      if (!mounted) return;
      _saveFailed = true;
      // Stays until it is saved: a sheet may be in front of it.
      _showMessage(
        'Your last change could not be saved.',
        action: SnackBarAction(
          label: 'Try again',
          onPressed: () => _update((items) => items),
        ),
        persist: true,
      );
      return;
    }
    if (!mounted || !_saveFailed) return;
    _saveFailed = false;
    // The error took the place of the message with Undo.
    if (_deleted.isNotEmpty) {
      _offerUndo();
    } else {
      ScaffoldMessenger.of(context).clearSnackBars();
    }
  }

  /// Opens one sheet at a time. The second tap of a double tap on its button
  /// lands on the page while the sheet still closes, and does nothing.
  Future<void> _openSheet(Future<void> Function() show) async {
    if (_hasSheet) return;
    _hasSheet = true;
    await show();
    _hasSheet = false;
  }

  void _addTasks() => unawaited(
    _openSheet(
      () => TaskSheet.show(
        context,
        today: _today,
        onSave: (title, due) {
          final id = '${widget.now().microsecondsSinceEpoch}';
          _update(
            (items) => [...items, ToDoItem(id: id, title: title, due: due)],
          );
        },
      ),
    ),
  );

  void _openTask(ToDoItem item) => unawaited(
    _openSheet(
      () => TaskSheet.show(
        context,
        today: _today,
        item: item,
        onSave: (title, due) => _replace(
          item.id,
          (current) => current.edited(title: title, due: due),
        ),
        onDelete: () => _delete([item]),
      ),
    ),
  );

  void _toggleTask(ToDoItem item) {
    unawaited(HapticFeedback.selectionClick());
    // Ticked and unticked again: it never left.
    if (!_settling.remove(item.id)) _settling.add(item.id);
    _settle?.cancel();
    _settle = Timer(AppConstants.settleTime, () => setState(_settling.clear));
    _replace(item.id, (current) => current.toggled());
  }

  void _replace(String id, ToDoItem Function(ToDoItem current) change) {
    _update(
      (items) => [
        for (final item in items) item.id == id ? change(item) : item,
      ],
    );
  }

  void _delete(List<ToDoItem> gone) {
    final ids = {for (final item in gone) item.id};
    _update((items) {
      for (var i = items.length - 1; i >= 0; i--) {
        if (ids.contains(items[i].id)) _deleted.add((i, items.removeAt(i)));
      }
      return items;
    });
    if (_deleted.isNotEmpty) _offerUndo();
  }

  void _offerUndo() {
    final message = _showMessage(
      _deleted.length == 1
          ? 'Task deleted'
          : '${_deleted.length} tasks deleted',
      action: SnackBarAction(label: 'Undo', onPressed: _putBack),
    );
    unawaited(
      message.closed.then((_) {
        // Not when a newer message took its place: another Undo brings back
        // all of them, and after an error Undo is offered again.
        if (identical(_message, message)) _deleted.clear();
      }),
    );
  }

  void _putBack() {
    if (!mounted) return;
    final deleted = _deleted.reversed.toList();
    _deleted.clear();
    _update((items) {
      for (final (place, item) in deleted) {
        items.insert(min(place, items.length), item);
      }
      return items;
    });
  }

  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> _showMessage(
    String text, {
    required SnackBarAction action,
    bool persist = false,
  }) {
    final message = (ScaffoldMessenger.of(context)..clearSnackBars())
        .showSnackBar(
          SnackBar(
            content: Text(text),
            action: action,
            duration: const Duration(seconds: 6),
            // People who use assistive navigation get all the time they need.
            persist: persist || MediaQuery.accessibleNavigationOf(context),
          ),
        );
    _message = message;
    return message;
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    // The title stands above the list, also where that is in the middle.
    final beside =
        MediaQuery.sizeOf(context).width -
        MediaQuery.paddingOf(context).horizontal -
        AppConstants.maxContentWidth;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20 + max(0, beside / 2),
        title: const Text(AppConstants.appName),
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppConstants.maxContentWidth,
            ),
            child: switch (items) {
              _ when _loadFailed => StatusMessage(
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
              [] => const StatusMessage(
                icon: Icons.checklist_rounded,
                title: 'Nothing to do yet',
                message:
                    'Write down what is on your mind. '
                    'Give it a day if it has one.',
              ),
              _ => _list(items),
            },
          ),
        ),
      ),
      floatingActionButton: items == null || _loadFailed
          ? null
          : FloatingActionButton.extended(
              onPressed: _addTasks,
              icon: const Icon(Icons.add),
              label: const Text('Add task'),
            ),
    );
  }

  Widget _list(List<ToDoItem> items) {
    // A task that was just ticked is still where it was.
    bool isShownAsDone(ToDoItem item) =>
        item.isCompleted != _settling.contains(item.id);
    final completed = [
      for (final item in items)
        if (isShownAsDone(item)) item,
    ];
    final groups = groupByDue(
      items.where((item) => !isShownAsDone(item)),
      today: _today.value,
    );
    // Without any dates there is nothing to tell apart.
    final hasDates = groups.keys.any((group) => group != DueGroup.anytime);

    final rows = <Widget>[
      _Progress(today: _today.value, items: items),
      if (groups.isEmpty) const _AllDone(),
      for (final MapEntry(key: group, value: items) in groups.entries) ...[
        if (hasDates)
          _GroupTitle(group.title, isLate: group == DueGroup.overdue)
        else
          const SizedBox(height: 12),
        ..._tiles(items),
      ],
      if (completed.isNotEmpty) ...[
        _CompletedTitle(
          count: completed.length,
          isOpen: _showCompleted,
          onToggle: () => setState(() => _showCompleted = !_showCompleted),
          // One that was just unticked is still among them.
          onClear: () => _delete([
            for (final item in completed)
              if (item.isCompleted) item,
          ]),
        ),
        if (_showCompleted) ..._tiles(completed),
      ],
    ];

    return ListView.builder(
      // The last task can be scrolled clear of the button.
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        96 + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: rows.length,
      itemBuilder: (_, index) => rows[index],
    );
  }

  Iterable<Widget> _tiles(List<ToDoItem> items) => [
    for (final (place, item) in items.indexed)
      TaskTile(
        key: ValueKey(item.id),
        item: item,
        today: _today.value,
        isFirst: place == 0,
        isLast: place == items.length - 1,
        onToggle: () => _toggleTask(item),
        onOpen: () => _openTask(item),
        onDelete: () => _delete([item]),
      ),
  ];
}

class _Progress extends StatelessWidget {
  const _Progress({required this.today, required this.items});

  final DateTime today;
  final List<ToDoItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = items.where((item) => item.isCompleted).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            MaterialLocalizations.of(context).formatFullDate(today),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: done / items.length,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$done of ${items.length} completed',
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text, {required this.isLate});

  final String text;
  final bool isLate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.titleMedium?.copyWith(
            color: isLate ? theme.colorScheme.error : null,
          ),
        ),
      ),
    );
  }
}

class _AllDone extends StatelessWidget {
  const _AllDone();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
      child: Row(
        children: [
          Icon(Icons.celebration_outlined, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text('All done', style: theme.textTheme.titleMedium)),
        ],
      ),
    );
  }
}

class _CompletedTitle extends StatelessWidget {
  const _CompletedTitle({
    required this.count,
    required this.isOpen,
    required this.onToggle,
    required this.onClear,
  });

  final int count;
  final bool isOpen;
  final VoidCallback onToggle;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 4),
    child: Row(
      children: [
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: MergeSemantics(
              child: Semantics(
                expanded: isOpen,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                    textStyle: Theme.of(context).textTheme.titleMedium,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  onPressed: onToggle,
                  iconAlignment: IconAlignment.end,
                  icon: Icon(isOpen ? Icons.expand_less : Icons.expand_more),
                  label: Text('Completed ($count)'),
                ),
              ),
            ),
          ),
        ),
        TextButton(
          onPressed: onClear,
          child: const Text('Clear', semanticsLabel: 'Delete completed tasks'),
        ),
      ],
    ),
  );
}
