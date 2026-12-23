import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:to_do_list_app/core/constants/app_constants.dart';

/// Asks for a task title. Returns the trimmed title, or `null` when cancelled.
Future<String?> showTaskDialog(BuildContext context, {String? initialTitle}) =>
    showDialog<String>(
      context: context,
      builder: (_) => TaskDialog(initialTitle: initialTitle),
    );

class TaskDialog extends StatefulWidget {
  const TaskDialog({super.key, this.initialTitle});

  /// The title to edit, or `null` for a new task.
  final String? initialTitle;

  @override
  State<TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<TaskDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialTitle,
  );

  String get _title => _controller.text.trim();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_title.isNotEmpty) Navigator.of(context).pop(_title);
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.initialTitle == null;
    return AlertDialog(
      scrollable: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadius),
      ),
      title: Text(
        isNew ? 'Add New Task' : 'Edit Task',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        inputFormatters: [
          LengthLimitingTextInputFormatter(AppConstants.maxTaskLength),
        ],
        decoration: const InputDecoration(
          labelText: 'Task',
          hintText: 'Enter task...',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ),
        // Keeps the dialog open when Enter is pressed on an empty title.
        onEditingComplete: _submit,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => FilledButton(
            onPressed: _title.isEmpty ? null : _submit,
            child: Text(isNew ? 'Add' : 'Save'),
          ),
        ),
      ],
    );
  }
}
