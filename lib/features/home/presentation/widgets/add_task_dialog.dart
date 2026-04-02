// lib/presentation/widgets/add_task_dialog.dart
//
// Bottom-sheet dialog for creating or editing a task.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:todo_offline_first/features/home/domain/entities/task_entity.dart';
import 'package:todo_offline_first/features/home/presentation/bloc/task_bloc.dart';

import '../bloc/task_event.dart';

class AddTaskDialog extends StatefulWidget {
  /// If non-null, the dialog is in edit mode.
  final TaskEntity? task;

  const AddTaskDialog({super.key, this.task});

  @override
  State<AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<AddTaskDialog> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    if (widget.task != null) {
      _titleCtrl.text = widget.task!.title;
      _descCtrl.text = widget.task!.description;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final bloc = context.read<TaskBloc>();

    if (widget.task == null) {
      // Add mode
      bloc.add(
        AddTaskEvent(
          title: _titleCtrl.text.trim(),
          description: _descCtrl.text.trim(),
        ),
      );
    } else {
      // Edit mode
      bloc.add(
        UpdateTaskEvent(
          widget.task!.copyWith(
            title: _titleCtrl.text.trim(),
            description: _descCtrl.text.trim(),
            updatedAt: DateTime.now().toUtc(),
            isSynced: false,
          ),
        ),
      );
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.task != null;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isEdit ? 'Edit Task' : 'New Task',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _titleCtrl,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecoration('Title'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Title is required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecoration('Description'),
              maxLines: 3,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF607BFF),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(isEdit ? 'Save Changes' : 'Add Task'),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFF7B7D80)),
      filled: true,
      fillColor: const Color(0xFF181C22),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF607BFF)),
      ),
    );
  }
}
