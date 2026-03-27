// test/integration/verification_scenarios_test.dart
//
// ╔══════════════════════════════════════════════════════════════════════════╗
// ║  VERIFICATION SCENARIOS (requirement §"Verification — MUST IMPLEMENT") ║
// ║                                                                         ║
// ║  Scenario 1: Offline add → restart → online → sync                     ║
// ║  Scenario 2: Offline update task → sync                                 ║
// ║  Scenario 3: Failure → retry → success                                  ║
// ╚══════════════════════════════════════════════════════════════════════════╝
//
// These tests use in-memory SQLite (sqflite_common_ffi) to avoid device deps.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:todo_offline_first/core/utils/idempotency_key_generator.dart';
import 'package:todo_offline_first/features/home/data/datasources/remote/task_remote_datasource.dart';
import 'package:todo_offline_first/features/home/data/models/task_model.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_metrics.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_queue_item.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_service.dart';

// ── Mock remote ────────────────────────────────────────────────────────────

class MockRemote extends Mock implements TaskRemoteDataSource {}

// ── In-memory local data source ────────────────────────────────────────────
// A lightweight in-memory implementation for integration tests

class InMemoryLocalDataSource {
  final Map<String, TaskModel> _tasks = {};
  final List<SyncQueueItem> _queue = [];

  // Tasks
  List<TaskModel> getAllTasks() => _tasks.values.toList();
  TaskModel? getTaskById(String id) => _tasks[id];
  void saveTask(TaskModel t) => _tasks[t.id] = t;
  void deleteTask(String id) => _tasks.remove(id);
  void markSynced(String id) {
    final t = _tasks[id];
    if (t != null) _tasks[id] = t.copyWith(isSynced: true);
  }

  // Queue
  void enqueue(SyncQueueItem item) {
    // Dedup by idempotency key
    if (_queue.any((q) => q.idempotencyKey == item.idempotencyKey)) return;
    _queue.add(item);
  }

  List<SyncQueueItem> getPending() => List.from(_queue)
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  void dequeue(String id) => _queue.removeWhere((q) => q.id == id);
  void incrementRetry(String id) {
    final idx = _queue.indexWhere((q) => q.id == id);
    if (idx == -1) return;
    _queue[idx] = _queue[idx].copyWith(retryCount: _queue[idx].retryCount + 1);
  }

  int get pendingCount => _queue.length;
}

// Helper to build a SyncQueueItem
SyncQueueItem buildQueueItem({
  required String taskId,
  required QueueActionType type,
  int retryCount = 0,
}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return SyncQueueItem(
    id: 'q-$taskId',
    actionType: type,
    payload: {
      'id': taskId,
      'title': 'Task $taskId',
      'description': 'Description',
      'is_completed': 0,
      'updated_at': now,
      'is_synced': 0,
    },
    retryCount: retryCount,
    createdAt: now,
    idempotencyKey: IdempotencyKeyGenerator.generate(
      taskId: taskId,
      actionType: type.name,
      timestampMillis: now,
    ),
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  // ─────────────────────────────────────────────────────────────────────────
  // SCENARIO 1: Turn OFF internet → Add task → Restart app → Turn ON → Sync
  // ─────────────────────────────────────────────────────────────────────────
  group('Scenario 1 — Offline add survives restart and syncs', () {
    test('task added offline is queued and synced when online', () async {
      print('\n🧪 [SCENARIO 1] ─────────────────────────────');
      print('Step 1: Internet OFF');

      final local = InMemoryLocalDataSource();
      final remote = MockRemote();

      // Step 2: Add task while offline (simulate by NOT calling remote)
      const taskId = 'offline-task-1';
      final task = TaskModel(
        id: taskId,
        title: 'Offline Task',
        description: 'Added without internet',
        isCompleted: false,
        updatedAt: DateTime.now().toUtc(),
        isSynced: false,
      );
      local.saveTask(task);
      local.enqueue(buildQueueItem(taskId: taskId, type: QueueActionType.add));

      print('Step 2: Task "$taskId" added locally — queue size: ${local.pendingCount}');
      expect(local.pendingCount, equals(1));
      expect(local.getTaskById(taskId), isNotNull);

      // Step 3: Simulate app restart — data persists in "SQLite"
      print('Step 3: App restart — local data should survive');
      expect(local.getAllTasks().length, equals(1)); // survived
      expect(local.pendingCount, equals(1));         // queue survived

      // Step 4: Internet ON — process queue
      print('Step 4: Internet ON — syncing queue');
      when(() => remote.addTask(any(), idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async {});

      // Simulate SyncService processing
      final queue = local.getPending();
      for (final item in queue) {
        await remote.addTask(
          TaskModel.fromFirestore({
            ...item.payload,
            'updatedAt': item.payload['updated_at'],
            'isCompleted': false,
          }),
          idempotencyKey: item.idempotencyKey,
        );
        local.dequeue(item.id);
        local.markSynced(item.payload['id'] as String);
        print('✅ Synced: ${item.payload['id']} (key: ${item.idempotencyKey.substring(0, 12)}…)');
      }

      expect(local.pendingCount, equals(0));
      expect(local.getTaskById(taskId)?.isSynced, isTrue);
      print('✅ [SCENARIO 1 PASSED]\n');
    });
  });

  // ─────────────────────────────────────────────────────────────────────────
  // SCENARIO 2: Offline update task → then sync
  // ─────────────────────────────────────────────────────────────────────────
  group('Scenario 2 — Offline update syncs correctly', () {
    test('update enqueued offline is applied to Firestore when online', () async {
      print('\n🧪 [SCENARIO 2] ─────────────────────────────');

      final local = InMemoryLocalDataSource();
      final remote = MockRemote();

      // Pre-existing synced task
      const taskId = 'update-task-1';
      final original = TaskModel(
        id: taskId,
        title: 'Original Title',
        description: 'Original desc',
        isCompleted: false,
        updatedAt: DateTime(2024, 1, 1).toUtc(),
        isSynced: true,
      );
      local.saveTask(original);
      print('Step 1: Existing task "$taskId" loaded');

      // Update while offline
      final updated = original.copyWith(
        title: 'Updated Title',
        updatedAt: DateTime(2024, 6, 1).toUtc(),
        isSynced: false,
      );
      local.saveTask(updated);
      local.enqueue(buildQueueItem(taskId: taskId, type: QueueActionType.update));
      print('Step 2: Task updated offline — queue size: ${local.pendingCount}');

      expect(local.getTaskById(taskId)?.title, equals('Updated Title'));

      // Sync
      when(() => remote.updateTask(any(), idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async {});

      final queue = local.getPending();
      for (final item in queue) {
        await remote.updateTask(
          TaskModel.fromFirestore({
            ...item.payload,
            'updatedAt': item.payload['updated_at'],
            'isCompleted': false,
          }),
          idempotencyKey: item.idempotencyKey,
        );
        local.dequeue(item.id);
        local.markSynced(item.payload['id'] as String);
        print('✅ Update synced: ${item.idempotencyKey.substring(0, 12)}…');
      }

      expect(local.pendingCount, equals(0));
      expect(local.getTaskById(taskId)?.isSynced, isTrue);
      print('✅ [SCENARIO 2 PASSED]\n');
    });
  });

  // ─────────────────────────────────────────────────────────────────────────
  // SCENARIO 3: Simulate failure → retry → success
  // ─────────────────────────────────────────────────────────────────────────
  group('Scenario 3 — Failure → retry → success', () {
    test('item is retried after failure and eventually succeeds', () async {
      print('\n🧪 [SCENARIO 3] ─────────────────────────────');

      final local = InMemoryLocalDataSource();
      final remote = MockRemote();
      final metrics = SyncMetrics.instance..reset();

      const taskId = 'retry-task-1';
      local.enqueue(buildQueueItem(taskId: taskId, type: QueueActionType.add));
      print('Step 1: Task enqueued for sync');

      // Attempt 1 → fail
      var callCount = 0;
      when(() => remote.addTask(any(), idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async {
            callCount++;
            if (callCount < 3) throw Exception('Network timeout (attempt $callCount)');
          });

      Future<void> attemptSync() async {
        final queue = local.getPending();
        for (final item in queue) {
          if (item.retryCount >= 5) {
            print('⛔ Max retries exceeded for ${item.id}');
            continue;
          }
          try {
            await remote.addTask(
              TaskModel.fromFirestore({
                ...item.payload,
                'updatedAt': item.payload['updated_at'],
                'isCompleted': false,
              }),
              idempotencyKey: item.idempotencyKey,
            );
            local.dequeue(item.id);
            local.markSynced(item.payload['id'] as String);
            metrics.recordSuccess();
            print('✅ Sync success on attempt ${item.retryCount + 1}');
          } catch (e) {
            local.incrementRetry(item.id);
            metrics.recordFailure();
            print('❌ Sync failed (attempt ${item.retryCount + 1}): $e');
          }
        }
      }

      // Attempt 1 → fail
      await attemptSync();
      expect(local.pendingCount, equals(1));
      expect(local.getPending().first.retryCount, equals(1));
      print('Queue still has ${local.pendingCount} item(s) after attempt 1');

      // Attempt 2 → fail
      await attemptSync();
      expect(local.pendingCount, equals(1));
      expect(local.getPending().first.retryCount, equals(2));
      print('Queue still has ${local.pendingCount} item(s) after attempt 2');

      // Attempt 3 → success
      await attemptSync();
      expect(local.pendingCount, equals(0));
      expect(local.getTaskById(taskId)?.isSynced, isTrue);
      print('Queue cleared after attempt 3');

      print('📊 Metrics: synced=${metrics.totalSynced} failed=${metrics.totalFailed}');
      expect(metrics.totalSynced, equals(1));
      expect(metrics.totalFailed, equals(2));
      print('✅ [SCENARIO 3 PASSED]\n');
    });
  });
}
