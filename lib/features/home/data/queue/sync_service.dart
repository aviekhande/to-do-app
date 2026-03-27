// lib/data/queue/sync_service.dart
//
// ╔══════════════════════════════════════════════════════════════════════════╗
// ║                         SYNC ENGINE                                     ║
// ║                                                                         ║
// ║  Responsibilities:                                                      ║
// ║  1. Process the offline write-queue FIFO                                ║
// ║  2. Exponential-backoff retry on failure                                ║
// ║  3. Idempotency — skip ops already processed (via UNIQUE key)           ║
// ║  4. Observability — logs + metrics for every operation                  ║
// ║  5. Triggered on app-start and network-reconnect                        ║
// ╚══════════════════════════════════════════════════════════════════════════╝

import 'dart:async';
import 'dart:math';

import 'package:todo_offline_first/core/logger/app_logger.dart';
import 'package:todo_offline_first/features/home/data/datasources/local/task_local_datasource.dart';
import 'package:todo_offline_first/features/home/data/datasources/remote/task_remote_datasource.dart';
import 'package:todo_offline_first/features/home/data/models/task_model.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_metrics.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_queue_item.dart';

class SyncService {
  final TaskLocalDataSource _local;
  final TaskRemoteDataSource _remote;
  final SyncMetrics _metrics;
  final StreamController<String> _syncController = StreamController<String>.broadcast();

  // Prevents concurrent sync runs (e.g. app-start + network reconnect racing)
  bool _isSyncing = false;

  // Maximum number of retries before we give up on an item for this session.
  static const int _maxRetries = 5;

  SyncService({
    required TaskLocalDataSource local,
    required TaskRemoteDataSource remote,
    required SyncMetrics metrics,
  })  : _local = local,
        _remote = remote,
        _metrics = metrics;

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Stream of Task IDs that have been successfully synced to remote.
  Stream<String> get onTaskSynced => _syncController.stream;

  /// Process all pending queue items.
  /// Called on:
  ///   • app start (from main.dart after DI setup)
  ///   • network reconnect (from NetworkBloc listener)
  Future<void> processPendingQueue() async {
    if (_isSyncing) {
      AppLogger.i('[SYNC] Already running — skipping duplicate trigger');
      return;
    }

    _isSyncing = true;

    try {
      final queue = await _local.getPendingQueue();
      final queueSize = queue.length;

      _metrics.setPendingQueue(queueSize);
      AppLogger.syncStart(queueSize);         // §8 — queue size before sync

      if (queue.isEmpty) {
        AppLogger.i('[SYNC] Queue is empty — nothing to do');
        return;
      }

      // Process items in FIFO order (already sorted by created_at ASC in DB)
      for (final item in queue) {
        await _processItem(item);
      }

      // Log final metrics after full pass
      AppLogger.syncMetrics(
        totalSynced: _metrics.totalSynced,
        totalFailed: _metrics.totalFailed,
        pendingQueue: await _local.getPendingQueueCount(),
      );
    } finally {
      _isSyncing = false;
    }
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  Future<void> _processItem(SyncQueueItem item) async {
    final taskId = _getTaskId(item);

    // Guard: skip items that have exceeded the per-session retry ceiling.
    // They remain in the queue and will be retried next app session.
    if (item.retryCount >= _maxRetries) {
      AppLogger.w(
        '[SYNC] Item ${item.idempotencyKey} has exceeded max retries '
        '(${item.retryCount}/$_maxRetries) — deferring to next session',
      );
      return;
    }

    try {
      await _executeRemoteOp(item);

      // Success path:
      await _local.dequeueOperation(item.id);   // remove from queue
      await _local.markSynced(taskId); // mark task as synced in DB

      _syncController.add(taskId); // Notify listeners

      _metrics.recordSuccess();
      AppLogger.syncSuccess(item.idempotencyKey); // §8 success log

    } catch (e) {
      // Failure path — exponential backoff, keep item in queue
      _metrics.recordFailure();
      AppLogger.syncFailed(item.idempotencyKey, e); // §8 failed log

      final nextRetry = item.retryCount + 1;
      await _local.incrementRetry(item.id);

      AppLogger.syncRetry(item.idempotencyKey, nextRetry); // §8 retry log

      // Exponential backoff: wait 2^retryCount * 500ms, capped at 30s
      final delayMs = min(500 * pow(2, item.retryCount).toInt(), 30000);
      AppLogger.i('[SYNC] Backing off for ${delayMs}ms before next attempt');
      await Future.delayed(Duration(milliseconds: delayMs));
    }
  }

  Future<void> _executeRemoteOp(SyncQueueItem item) async {
    switch (item.actionType) {
      case QueueActionType.add:
        final task = TaskModel.fromFirestore({
          ...item.payload,
          'updatedAt': item.payload['updated_at'] ?? item.payload['updatedAt'],
          'isCompleted': item.payload['is_completed'] == 1 ||
              item.payload['isCompleted'] == true,
        });
        await _remote.addTask(task, idempotencyKey: item.idempotencyKey);

      case QueueActionType.update:
        final task = TaskModel.fromFirestore({
          ...item.payload,
          'updatedAt': item.payload['updated_at'] ?? item.payload['updatedAt'],
          'isCompleted': item.payload['is_completed'] == 1 ||
              item.payload['isCompleted'] == true,
        });
        await _remote.updateTask(task, idempotencyKey: item.idempotencyKey);

      case QueueActionType.delete:
        final taskId = item.payload['id'] as String;
        await _remote.deleteTask(taskId, idempotencyKey: item.idempotencyKey);
    }
  }

  String _getTaskId(SyncQueueItem item) {
    return item.payload['id'] as String;
  }
}
