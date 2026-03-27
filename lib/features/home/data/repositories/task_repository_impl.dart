// lib/data/repositories/task_repository_impl.dart
//
// ╔══════════════════════════════════════════════════════════════════════════╗
// ║  OFFLINE-FIRST FLOW                                                     ║
// ║                                                                         ║
// ║  READ:                                                                  ║
// ║    1. Return tasks from SQLite immediately (instant UI)                 ║
// ║    2. In background: fetch from Firestore, merge via LWW, refresh UI   ║
// ║                                                                         ║
// ║  WRITE (add / update / delete):                                         ║
// ║    1. Apply mutation to local SQLite (isSynced = false)                 ║
// ║    2. Enqueue operation in sync_queue table with idempotency key        ║
// ║    3. SyncService will process the queue when online                    ║
// ║                                                                         ║
// ║  CONFLICT RESOLUTION: Last Write Wins (updatedAt timestamp)             ║
// ╚══════════════════════════════════════════════════════════════════════════╝

import 'package:uuid/uuid.dart';
import 'package:todo_offline_first/core/logger/app_logger.dart';
import 'package:todo_offline_first/core/utils/idempotency_key_generator.dart';
import 'package:todo_offline_first/features/home/data/datasources/local/task_local_datasource.dart';
import 'package:todo_offline_first/features/home/data/datasources/remote/task_remote_datasource.dart';
import 'package:todo_offline_first/features/home/data/models/task_model.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_queue_item.dart';
import 'package:todo_offline_first/features/home/domain/entities/task_entity.dart';
import 'package:todo_offline_first/features/home/domain/repositories/task_repository.dart';

class TaskRepositoryImpl implements TaskRepository {
  final TaskLocalDataSource _local;
  final TaskRemoteDataSource _remote;

  static const _uuid = Uuid();

  TaskRepositoryImpl({
    required TaskLocalDataSource local,
    required TaskRemoteDataSource remote,
  })  : _local = local,
        _remote = remote;

  // ── Read ───────────────────────────────────────────────────────────────────

  @override
  Future<List<TaskEntity>> getLocalTasks() async {
    AppLogger.i('[REPO] Loading tasks from local DB');
    return _local.getAllTasks();
  }

  // ── Add ────────────────────────────────────────────────────────────────────

  @override
  Future<void> addTask(TaskEntity task) async {
    AppLogger.i('[REPO] Adding task locally: ${task.id}');

    final model = TaskModel.fromEntity(task).copyWith(isSynced: false);

    // 1. Persist locally first
    await _local.saveTask(model);

    // 2. Enqueue remote operation
    await _enqueue(
      taskId: task.id,
      actionType: QueueActionType.add,
      payload: model.toSqlite(),
    );
  }

  // ── Update ─────────────────────────────────────────────────────────────────

  @override
  Future<void> updateTask(TaskEntity task) async {
    AppLogger.i('[REPO] Updating task locally: ${task.id}');

    final model = TaskModel.fromEntity(task).copyWith(isSynced: false);

    // 1. Update local DB
    await _local.updateTask(model);

    // 2. Enqueue remote operation
    await _enqueue(
      taskId: task.id,
      actionType: QueueActionType.update,
      payload: model.toSqlite(),
    );
  }

  // ── Delete ─────────────────────────────────────────────────────────────────

  @override
  Future<void> deleteTask(String taskId) async {
    AppLogger.i('[REPO] Deleting task locally: $taskId');

    // 1. Delete from local DB
    await _local.deleteTask(taskId);

    // 2. Enqueue delete operation with minimal payload (just the ID)
    await _enqueue(
      taskId: taskId,
      actionType: QueueActionType.delete,
      payload: {'id': taskId},
    );
  }

  // ── Remote sync (pull) ─────────────────────────────────────────────────────

  @override
  Future<List<TaskEntity>> syncFromRemote() async {
    AppLogger.i('[REPO] Fetching tasks from Firestore');

    final remoteTasks = await _remote.getAllTasks();

    AppLogger.i('[REPO] Received ${remoteTasks.length} tasks from Firestore');

    // Merge strategy: Last Write Wins on updatedAt
    for (final remoteTask in remoteTasks) {
      final localTask = await _local.getTaskById(remoteTask.id);

      if (localTask == null) {
        // New task from remote — save it
        await _local.saveTask(remoteTask);
        AppLogger.d('[REPO][LWW] New remote task saved: ${remoteTask.id}');
      } else {
        // Both exist — keep whichever was updated more recently
        if (remoteTask.updatedAt.isAfter(localTask.updatedAt)) {
          await _local.updateTask(remoteTask);
          AppLogger.d(
            '[REPO][LWW] Remote wins for task ${remoteTask.id}: '
            'remote=${remoteTask.updatedAt} > local=${localTask.updatedAt}',
          );
        } else {
          AppLogger.d(
            '[REPO][LWW] Local wins for task ${remoteTask.id}: '
            'local=${localTask.updatedAt} >= remote=${remoteTask.updatedAt}',
          );
          // Local is newer — do nothing, local write will sync via queue
        }
      }
    }

    return _local.getAllTasks();
  }

  // ── Private queue helper ───────────────────────────────────────────────────

  Future<void> _enqueue({
    required String taskId,
    required QueueActionType actionType,
    required Map<String, dynamic> payload,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    final key = IdempotencyKeyGenerator.generate(
      taskId: taskId,
      actionType: actionType.name,
      timestampMillis: now,
    );

    final item = SyncQueueItem(
      id: _uuid.v4(),
      actionType: actionType,
      payload: payload,
      retryCount: 0,
      createdAt: now,
      idempotencyKey: key,
    );

    // The DB layer uses ConflictAlgorithm.ignore on idempotency_key UNIQUE
    // so duplicate enqueues are silently dropped — idempotency guarantee.
    await _local.enqueueOperation(item);

    AppLogger.i(
      '[REPO] Enqueued ${actionType.name} for task $taskId '
      '(key: ${key.substring(0, 12)}…)',
    );
  }
}
