// test/unit/sync_service_test.dart
//
// Tests for SyncService:
//  • Processes queue items in order
//  • Retries on failure and increments retry count
//  • Dequeues successfully processed items
//  • Skips items exceeding max retries

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:todo_offline_first/features/home/data/datasources/local/task_local_datasource.dart';
import 'package:todo_offline_first/features/home/data/datasources/remote/task_remote_datasource.dart';
import 'package:todo_offline_first/features/home/data/models/task_model.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_metrics.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_queue_item.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_service.dart';

class MockLocal extends Mock implements TaskLocalDataSource {}
class MockRemote extends Mock implements TaskRemoteDataSource {}

SyncQueueItem makeQueueItem({
  String id = 'q-1',
  QueueActionType type = QueueActionType.add,
  int retryCount = 0,
}) {
  return SyncQueueItem(
    id: id,
    actionType: type,
    payload: {
      'id': 'task-1',
      'title': 'T',
      'description': 'D',
      'is_completed': 0,
      'updated_at': DateTime(2024).millisecondsSinceEpoch,
      'is_synced': 0,
    },
    retryCount: retryCount,
    createdAt: DateTime.now().millisecondsSinceEpoch,
    idempotencyKey: 'ikey-$id',
  );
}

void main() {
  late MockLocal local;
  late MockRemote remote;
  late SyncMetrics metrics;
  late SyncService service;

  setUp(() {
    local = MockLocal();
    remote = MockRemote();
    metrics = SyncMetrics.instance..reset();
    service = SyncService(local: local, remote: remote, metrics: metrics);

    registerFallbackValue(
      TaskModel(
        id: 'task-1',
        title: 'T',
        description: 'D',
        isCompleted: false,
        updatedAt: DateTime(2024),
        isSynced: false,
      ),
    );
  });

  group('SyncService.processPendingQueue', () {
    test('does nothing when queue is empty', () async {
      when(() => local.getPendingQueue()).thenAnswer((_) async => []);
      when(() => local.getPendingQueueCount()).thenAnswer((_) async => 0);

      await service.processPendingQueue();

      verifyNever(() => remote.addTask(any(), idempotencyKey: any(named: 'idempotencyKey')));
    });

    test('dequeues item and marks synced on success', () async {
      final item = makeQueueItem();

      when(() => local.getPendingQueue()).thenAnswer((_) async => [item]);
      when(() => local.getPendingQueueCount()).thenAnswer((_) async => 0);
      when(() => remote.addTask(any(), idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async {});
      when(() => local.dequeueOperation(any())).thenAnswer((_) async {});
      when(() => local.markSynced(any())).thenAnswer((_) async {});

      await service.processPendingQueue();

      verify(() => local.dequeueOperation('q-1')).called(1);
      verify(() => local.markSynced('task-1')).called(1);
      expect(metrics.totalSynced, equals(1));
      expect(metrics.totalFailed, equals(0));
    });

    test('increments retry count on failure (does not dequeue)', () async {
      final item = makeQueueItem();

      when(() => local.getPendingQueue()).thenAnswer((_) async => [item]);
      when(() => local.getPendingQueueCount()).thenAnswer((_) async => 1);
      when(() => remote.addTask(any(), idempotencyKey: any(named: 'idempotencyKey')))
          .thenThrow(Exception('network error'));
      when(() => local.incrementRetry(any())).thenAnswer((_) async {});

      await service.processPendingQueue();

      verify(() => local.incrementRetry('q-1')).called(1);
      verifyNever(() => local.dequeueOperation(any()));
      expect(metrics.totalFailed, equals(1));
    });

    test('skips item when retryCount >= maxRetries (5)', () async {
      final item = makeQueueItem(retryCount: 5); // at limit

      when(() => local.getPendingQueue()).thenAnswer((_) async => [item]);
      when(() => local.getPendingQueueCount()).thenAnswer((_) async => 1);

      await service.processPendingQueue();

      verifyNever(() => remote.addTask(any(), idempotencyKey: any(named: 'idempotencyKey')));
      verifyNever(() => local.incrementRetry(any()));
      verifyNever(() => local.dequeueOperation(any()));
    });

    test('processes delete action correctly', () async {
      final item = makeQueueItem(id: 'q-del', type: QueueActionType.delete);

      when(() => local.getPendingQueue()).thenAnswer((_) async => [item]);
      when(() => local.getPendingQueueCount()).thenAnswer((_) async => 0);
      when(() => remote.deleteTask(any(), idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async {});
      when(() => local.dequeueOperation(any())).thenAnswer((_) async {});
      when(() => local.markSynced(any())).thenAnswer((_) async {});

      await service.processPendingQueue();

      verify(() => remote.deleteTask('task-1', idempotencyKey: any(named: 'idempotencyKey')))
          .called(1);
    });

    test('concurrent calls do not double-process (isSyncing guard)', () async {
      when(() => local.getPendingQueue()).thenAnswer((_) async => []);
      when(() => local.getPendingQueueCount()).thenAnswer((_) async => 0);

      // Fire two concurrent syncs
      final f1 = service.processPendingQueue();
      final f2 = service.processPendingQueue();
      await Future.wait([f1, f2]);

      // getPendingQueue should only be called once (second call skipped)
      verify(() => local.getPendingQueue()).called(1);
    });
  });
}
