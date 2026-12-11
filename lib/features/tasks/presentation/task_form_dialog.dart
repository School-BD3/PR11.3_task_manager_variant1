// Flutter 3.50 marks the Material library as deprecated during its migration.
// Keep the stable Flutter Material API for compatibility with this project.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../domain/task.dart';

class TaskFormDialog extends StatefulWidget {
  const TaskFormDialog({super.key, this.task});
  final Task? task;

  @override
  State<TaskFormDialog> createState() => _TaskFormDialogState();
}

class _TaskFormDialogState extends State<TaskFormDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.task?.title ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.task == null ? 'Нова задача' : 'Редагувати задачу'),
        content: TextField(
          controller: _controller,
          autofocus: true,
          maxLength: 120,
          decoration: const InputDecoration(labelText: 'Назва задачі', hintText: 'Наприклад, виконати практичну'),
          onSubmitted: (_) => _save(context),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Скасувати')),
          FilledButton(onPressed: () => _save(context), child: const Text('Зберегти')),
        ],
      );

  void _save(BuildContext context) {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    Navigator.pop(context, title);
  }
}
