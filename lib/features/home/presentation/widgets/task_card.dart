// lib/presentation/widgets/task_card.dart
//
// Individual task row with:
//  • Checkbox to toggle completion
//  • Sync indicator (grey dot = unsynced, green = synced)
//  • Swipe-to-delete
//  • Tap to edit

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:todo_offline_first/features/home/domain/entities/task_entity.dart';
import 'package:todo_offline_first/features/home/presentation/bloc/task_bloc.dart';
import 'package:todo_offline_first/features/home/presentation/widgets/add_task_dialog.dart';

import '../bloc/task_event.dart';

class TaskCard extends StatelessWidget {
  final TaskEntity task;

  const TaskCard({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        context.read<TaskBloc>().add(DeleteTaskEvent(task.id));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task deleted')),
        );
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFE74C3C),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: GestureDetector(
        onTap: () => _openEdit(context),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF181C22),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFF2E3237),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              // Completion checkbox
              GestureDetector(
                onTap: () =>
                    context.read<TaskBloc>().add(ToggleTaskEvent(task)),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: task.isCompleted
                        ? const Color(0xFF59C38E)
                        : Colors.transparent,
                    border: Border.all(
                      color: task.isCompleted
                          ? const Color(0xFF59C38E)
                          : const Color(0xFF44474C),
                      width: 2,
                    ),
                  ),
                  child: task.isCompleted
                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                      : null,
                ),
              ),
              const SizedBox(width: 14),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        color: task.isCompleted
                            ? const Color(0xFF7B7D80)
                            : Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        decoration: task.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (task.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        task.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF7B7D80),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Sync status indicator
              _SyncIndicator(isSynced: task.isSynced),
            ],
          ),
        ),
      ),
    );
  }

  void _openEdit(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0D1117),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => BlocProvider.value(
        value: context.read<TaskBloc>(),
        child: AddTaskDialog(task: task),
      ),
    );
  }
}

class _SyncIndicator extends StatelessWidget {
  final bool isSynced;
  const _SyncIndicator({required this.isSynced});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: isSynced ? 'Synced' : 'Pending sync',
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSynced
              ? const Color(0xFF59C38E) // green = synced
              : const Color(0xFFE57373), // red = unsynced
        ),
      ),
    );
  }
}
