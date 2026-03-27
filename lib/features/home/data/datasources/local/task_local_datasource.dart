// lib/data/datasources/local/task_local_datasource.dart
//
// All task-related reads/writes on SQLite go through this class.
// It converts raw rows to TaskModel objects and delegates to LocalDatabase.

import 'package:todo_offline_first/core/error/exceptions.dart';
import 'package:todo_offline_first/core/logger/app_logger.dart';
import 'package:todo_offline_first/features/home/data/datasources/local/local_database.dart';
import 'package:todo_offline_first/features/home/data/models/task_model.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_queue_item.dart';

abstract class TaskLocalDataSource {
  Future<List<TaskModel>> getAllTasks();
  Future<void> saveTask(TaskModel task);
  Future<void> updateTask(TaskModel task);
  Future<void> deleteTask(String id);
  Future<void> markSynced(String id);

  // Conflict resolution helper
  Future<TaskModel?> getTaskById(String id);

  // Queue operations
  Future<void> enqueueOperation(SyncQueueItem item);
  Future<List<SyncQueueItem>> getPendingQueue();
  Future<int> getPendingQueueCount();
  Future<void> dequeueOperation(String queueItemId);
  Future<void> incrementRetry(String queueItemId);
}

class TaskLocalDataSourceImpl implements TaskLocalDataSource {
  final LocalDatabase _db;

  TaskLocalDataSourceImpl(this._db);

  // ── Tasks ──────────────────────────────────────────────────────────────────

  @override
  Future<List<TaskModel>> getAllTasks() async {
    try {
      final rows = await _db.getAllTasks();
      return rows.map(TaskModel.fromSqlite).toList();
    } catch (e, st) {
      AppLogger.e('getAllTasks failed', error: e, stackTrace: st);
      throw LocalStorageException('Failed to load tasks: $e');
    }
  }

  @override
  Future<TaskModel?> getTaskById(String id) async {
    try {
      final row = await _db.getTaskById(id);
      return row == null ? null : TaskModel.fromSqlite(row);
    } catch (e) {
      throw LocalStorageException('getTaskById failed: $e');
    }
  }

  @override
  Future<void> saveTask(TaskModel task) async {
    try {
      await _db.insertTask(task.toSqlite());
    } catch (e) {
      throw LocalStorageException('saveTask failed: $e');
    }
  }

  @override
  Future<void> updateTask(TaskModel task) async {
    try {
      await _db.updateTask(task.toSqlite());
    } catch (e) {
      throw LocalStorageException('updateTask failed: $e');
    }
  }

  @override
  Future<void> deleteTask(String id) async {
    try {
      await _db.deleteTask(id);
    } catch (e) {
      throw LocalStorageException('deleteTask failed: $e');
    }
  }

  @override
  Future<void> markSynced(String id) async {
    try {
      await _db.markTaskSynced(id);
    } catch (e) {
      throw LocalStorageException('markSynced failed: $e');
    }
  }

  // ── Queue ──────────────────────────────────────────────────────────────────

  @override
  Future<void> enqueueOperation(SyncQueueItem item) async {
    try {
      // ConflictAlgorithm.ignore in the DB layer ensures no duplicates
      // even if the same idempotency key is enqueued twice.
      await _db.enqueue(item.toSqlite());
    } catch (e) {
      throw LocalStorageException('enqueueOperation failed: $e');
    }
  }

  @override
  Future<List<SyncQueueItem>> getPendingQueue() async {
    try {
      final rows = await _db.getPendingQueue();
      return rows.map(SyncQueueItem.fromSqlite).toList();
    } catch (e) {
      throw LocalStorageException('getPendingQueue failed: $e');
    }
  }

  @override
  Future<int> getPendingQueueCount() async {
    return _db.getPendingQueueCount();
  }

  @override
  Future<void> dequeueOperation(String queueItemId) async {
    try {
      await _db.dequeue(queueItemId);
    } catch (e) {
      throw LocalStorageException('dequeueOperation failed: $e');
    }
  }

  @override
  Future<void> incrementRetry(String queueItemId) async {
    try {
      await _db.incrementRetry(queueItemId);
    } catch (e) {
      throw LocalStorageException('incrementRetry failed: $e');
    }
  }
}
