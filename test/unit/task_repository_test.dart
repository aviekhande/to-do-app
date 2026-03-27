// test/unit/task_repository_test.dart
//
// Tests for TaskRepositoryImpl covering:
//  • getLocalTasks returns local data
//  • addTask saves locally and enqueues
//  • syncFromRemote applies Last-Write-Wins correctly

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:todo_offline_first/features/home/data/datasources/local/task_local_datasource.dart';
import 'package:todo_offline_first/features/home/data/datasources/remote/task_remote_datasource.dart';
import 'package:todo_offline_first/features/home/data/models/task_model.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_queue_item.dart';
import 'package:todo_offline_first/features/home/data/repositories/task_repository_impl.dart';
import 'package:todo_offline_first/features/home/domain/entities/task_entity.dart';

// ── Mocks ──────────────────────────────────────────────────────────────────

class MockLocalDataSource extends Mock implements TaskLocalDataSource {}
class MockRemoteDataSource extends Mock implements TaskRemoteDataSource {}

// ── Helpers ────────────────────────────────────────────────────────────────

TaskModel makeTask({
  String id = 'task-1',
  String title = 'Test Task',
  DateTime? updatedAt,
  bool isSynced = false,
}) {
  return TaskModel(
    id: id,
    title: title,
    description: 'desc',
    isCompleted: false,
    updatedAt: updatedAt ?? DateTime(2024, 1, 1),
    isSynced: isSynced,
  );
}

void main() {
  late MockLocalDataSource local;
  late MockRemoteDataSource remote;
  late TaskRepositoryImpl repo;

  setUp(() {
    local = MockLocalDataSource();
    remote = MockRemoteDataSource();
    repo = TaskRepositoryImpl(local: local, remote: remote);

    // Register fallback values for mocktail
    registerFallbackValue(makeTask());
    registerFallbackValue(
      SyncQueueItem(
        id: 'q-1',
        actionType: QueueActionType.add,
        payload: {},
        retryCount: 0,
        createdAt: 0,
        idempotencyKey: 'key',
      ),
    );
  });

  // ── getLocalTasks ────────────────────────────────────────────────────────

  group('getLocalTasks', () {
    test('returns tasks from local datasource', () async {
      final tasks = [makeTask(id: 'task-1'), makeTask(id: 'task-2')];
      when(() => local.getAllTasks()).thenAnswer((_) async => tasks);

      final result = await repo.getLocalTasks();

      expect(result, equals(tasks));
      verify(() => local.getAllTasks()).called(1);
      verifyNever(() => remote.getAllTasks());
    });
  });

  // ── addTask ───────────────────────────────────────────────────────────────

  group('addTask', () {
    test('saves task locally and enqueues operation', () async {
      when(() => local.saveTask(any())).thenAnswer((_) async {});
      when(() => local.enqueueOperation(any())).thenAnswer((_) async {});

      final task = makeTask();
      await repo.addTask(task);

      verify(() => local.saveTask(any())).called(1);
      verify(() => local.enqueueOperation(any())).called(1);
      verifyNever(() => remote.addTask(any(), idempotencyKey: any(named: 'idempotencyKey')));
    });

    test('enqueued item has action type ADD', () async {
      SyncQueueItem? captured;

      when(() => local.saveTask(any())).thenAnswer((_) async {});
      when(() => local.enqueueOperation(any())).thenAnswer((invoc) async {
        captured = invoc.positionalArguments.first as SyncQueueItem;
      });

      await repo.addTask(makeTask());

      expect(captured?.actionType, QueueActionType.add);
    });
  });

  // ── deleteTask ────────────────────────────────────────────────────────────

  group('deleteTask', () {
    test('deletes locally and enqueues delete operation', () async {
      when(() => local.deleteTask(any())).thenAnswer((_) async {});
      when(() => local.enqueueOperation(any())).thenAnswer((_) async {});

      await repo.deleteTask('task-1');

      verify(() => local.deleteTask('task-1')).called(1);
      final captured = verify(() => local.enqueueOperation(captureAny()))
          .captured
          .first as SyncQueueItem;
      expect(captured.actionType, QueueActionType.delete);
    });
  });

  // ── syncFromRemote (Last-Write-Wins) ──────────────────────────────────────

  group('syncFromRemote — Last-Write-Wins', () {
    final older = DateTime(2024, 1, 1);
    final newer = DateTime(2024, 6, 1);

    test('saves new remote task when not in local DB', () async {
      final remoteTask = makeTask(id: 'new-task', updatedAt: newer, isSynced: true);

      when(() => remote.getAllTasks()).thenAnswer((_) async => [remoteTask]);
      when(() => local.getTaskById('new-task')).thenAnswer((_) async => null);
      when(() => local.saveTask(any())).thenAnswer((_) async {});
      when(() => local.getAllTasks()).thenAnswer((_) async => [remoteTask]);

      await repo.syncFromRemote();

      verify(() => local.saveTask(any())).called(1);
    });

    test('remote wins when remote.updatedAt > local.updatedAt', () async {
      final localTask = makeTask(id: 'task-1', updatedAt: older);
      final remoteTask = makeTask(id: 'task-1', updatedAt: newer, isSynced: true);

      when(() => remote.getAllTasks()).thenAnswer((_) async => [remoteTask]);
      when(() => local.getTaskById('task-1')).thenAnswer((_) async => localTask);
      when(() => local.updateTask(any())).thenAnswer((_) async {});
      when(() => local.getAllTasks()).thenAnswer((_) async => [remoteTask]);

      await repo.syncFromRemote();

      verify(() => local.updateTask(any())).called(1);
    });

    test('local wins when local.updatedAt >= remote.updatedAt', () async {
      final localTask = makeTask(id: 'task-1', updatedAt: newer);
      final remoteTask = makeTask(id: 'task-1', updatedAt: older, isSynced: true);

      when(() => remote.getAllTasks()).thenAnswer((_) async => [remoteTask]);
      when(() => local.getTaskById('task-1')).thenAnswer((_) async => localTask);
      when(() => local.getAllTasks()).thenAnswer((_) async => [localTask]);

      await repo.syncFromRemote();

      verifyNever(() => local.updateTask(any()));
    });
  });

  // ── Idempotency key uniqueness ────────────────────────────────────────────

  group('Idempotency key', () {
    test('two rapid addTask calls produce different idempotency keys', () async {
      final captured = <SyncQueueItem>[];

      when(() => local.saveTask(any())).thenAnswer((_) async {});
      when(() => local.enqueueOperation(any())).thenAnswer((invoc) async {
        captured.add(invoc.positionalArguments.first as SyncQueueItem);
      });

      // Add two different tasks
      await repo.addTask(makeTask(id: 'task-a'));
      await repo.addTask(makeTask(id: 'task-b'));

      expect(captured.length, equals(2));
      expect(captured[0].idempotencyKey, isNot(equals(captured[1].idempotencyKey)));
    });
  });
}
