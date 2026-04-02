


// ─────────────────────────────────────────────────────────────────────────────
// STATES
// ─────────────────────────────────────────────────────────────────────────────

import 'package:equatable/equatable.dart';

import '../../domain/entities/task_entity.dart';

abstract class TaskState extends Equatable {
  const TaskState();
  @override
  List<Object?> get props => [];
}

class TaskInitial extends TaskState {}

class TaskLoaded extends TaskState {
  final List<TaskEntity> tasks;
  final bool isSyncing;
  final String? errorMessage;

  const TaskLoaded({
    required this.tasks,
    this.isSyncing = false,
    this.errorMessage,
  });

  TaskLoaded copyWith({
    List<TaskEntity>? tasks,
    bool? isSyncing,
    String? errorMessage,
  }) {
    return TaskLoaded(
      tasks: tasks ?? this.tasks,
      isSyncing: isSyncing ?? this.isSyncing,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [tasks, isSyncing, errorMessage];
}

class TaskError extends TaskState {
  final String message;
  const TaskError(this.message);
  @override
  List<Object?> get props => [message];
}