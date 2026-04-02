// ─────────────────────────────────────────────────────────────────────────────
// EVENTS
// ─────────────────────────────────────────────────────────────────────────────

import 'package:equatable/equatable.dart';

import '../../domain/entities/task_entity.dart';

abstract class TaskEvent extends Equatable {
  const TaskEvent();
  @override
  List<Object?> get props => [];
}

class LoadTasksEvent extends TaskEvent {
  const LoadTasksEvent();
}

class AddTaskEvent extends TaskEvent {
  final String title;
  final String description;
  const AddTaskEvent({required this.title, required this.description});
  @override
  List<Object?> get props => [title, description];
}

class ToggleTaskEvent extends TaskEvent {
  final TaskEntity task;
  const ToggleTaskEvent(this.task);
  @override
  List<Object?> get props => [task];
}

class UpdateTaskEvent extends TaskEvent {
  final TaskEntity task;
  const UpdateTaskEvent(this.task);
  @override
  List<Object?> get props => [task];
}

class DeleteTaskEvent extends TaskEvent {
  final String taskId;
  const DeleteTaskEvent(this.taskId);
  @override
  List<Object?> get props => [taskId];
}

class TasksSyncedEvent extends TaskEvent {
  final List<TaskEntity> tasks;
  const TasksSyncedEvent(this.tasks);
  @override
  List<Object?> get props => [tasks];
}
