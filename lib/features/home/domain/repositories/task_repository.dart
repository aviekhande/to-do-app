// lib/domain/repositories/task_repository.dart
//
// Abstract contract that the data layer must fulfill.
// Use-cases depend ONLY on this interface — never on implementations.
// This enables easy testing with mock repositories.

import 'package:todo_offline_first/features/home/domain/entities/task_entity.dart';

abstract class TaskRepository {
  /// Returns tasks from local DB immediately (instant UI from cache).
  Future<List<TaskEntity>> getLocalTasks();

  /// Adds a task locally and queues a remote sync operation.
  Future<void> addTask(TaskEntity task);

  /// Updates a task locally and queues a remote sync operation.
  Future<void> updateTask(TaskEntity task);

  /// Deletes a task locally and queues a remote sync operation.
  Future<void> deleteTask(String taskId);

  /// Pulls all tasks from Firebase and merges into local DB
  /// using Last-Write-Wins on updatedAt.
  Future<List<TaskEntity>> syncFromRemote();
}
