// lib/domain/usecases/task_usecases.dart
//
// One class per use-case — each wraps a single repository call.
// Following the Single Responsibility Principle from SOLID.

import 'package:todo_offline_first/features/home/domain/entities/task_entity.dart';
import 'package:todo_offline_first/features/home/domain/repositories/task_repository.dart';

// ── Get local tasks ──────────────────────────────────────────────────────────

class GetLocalTasksUseCase {
  final TaskRepository _repository;
  GetLocalTasksUseCase(this._repository);

  Future<List<TaskEntity>> call() => _repository.getLocalTasks();
}

// ── Add task ─────────────────────────────────────────────────────────────────

class AddTaskUseCase {
  final TaskRepository _repository;
  AddTaskUseCase(this._repository);

  Future<void> call(TaskEntity task) => _repository.addTask(task);
}

// ── Update task ──────────────────────────────────────────────────────────────

class UpdateTaskUseCase {
  final TaskRepository _repository;
  UpdateTaskUseCase(this._repository);

  Future<void> call(TaskEntity task) => _repository.updateTask(task);
}

// ── Delete task ──────────────────────────────────────────────────────────────

class DeleteTaskUseCase {
  final TaskRepository _repository;
  DeleteTaskUseCase(this._repository);

  Future<void> call(String taskId) => _repository.deleteTask(taskId);
}

// ── Sync from remote ─────────────────────────────────────────────────────────

class SyncFromRemoteUseCase {
  final TaskRepository _repository;
  SyncFromRemoteUseCase(this._repository);

  Future<List<TaskEntity>> call() => _repository.syncFromRemote();
}
