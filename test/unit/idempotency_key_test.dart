// test/unit/idempotency_key_test.dart
//
// Unit tests for:
//   1. IdempotencyKeyGenerator — determinism, uniqueness, format
//   2. Queue deduplication — same key inserted twice is silently dropped

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:todo_offline_first/core/utils/idempotency_key_generator.dart';
import 'package:todo_offline_first/features/home/data/datasources/local/local_database.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_queue_item.dart';

void main() {
  // ── IdempotencyKeyGenerator ──────────────────────────────────────────────

  group('IdempotencyKeyGenerator', () {
    const taskId = 'task-abc-123';
    const actionType = 'add';
    const ts = 1700000000000;

    test('produces a 64-character hex string (SHA-256)', () {
      final key = IdempotencyKeyGenerator.generate(
        taskId: taskId,
        actionType: actionType,
        timestampMillis: ts,
      );
      expect(key.length, equals(64));
      expect(RegExp(r'^[a-f0-9]+$').hasMatch(key), isTrue);
    });

    test('is deterministic — same inputs produce same output', () {
      final key1 = IdempotencyKeyGenerator.generate(
        taskId: taskId,
        actionType: actionType,
        timestampMillis: ts,
      );
      final key2 = IdempotencyKeyGenerator.generate(
        taskId: taskId,
        actionType: actionType,
        timestampMillis: ts,
      );
      expect(key1, equals(key2));
    });

    test('different taskId → different key', () {
      final key1 = IdempotencyKeyGenerator.generate(
        taskId: 'task-001',
        actionType: actionType,
        timestampMillis: ts,
      );
      final key2 = IdempotencyKeyGenerator.generate(
        taskId: 'task-002',
        actionType: actionType,
        timestampMillis: ts,
      );
      expect(key1, isNot(equals(key2)));
    });

    test('different actionType → different key', () {
      final key1 = IdempotencyKeyGenerator.generate(
        taskId: taskId,
        actionType: 'add',
        timestampMillis: ts,
      );
      final key2 = IdempotencyKeyGenerator.generate(
        taskId: taskId,
        actionType: 'delete',
        timestampMillis: ts,
      );
      expect(key1, isNot(equals(key2)));
    });

    test('different timestamp → different key', () {
      final key1 = IdempotencyKeyGenerator.generate(
        taskId: taskId,
        actionType: actionType,
        timestampMillis: ts,
      );
      final key2 = IdempotencyKeyGenerator.generate(
        taskId: taskId,
        actionType: actionType,
        timestampMillis: ts + 1,
      );
      expect(key1, isNot(equals(key2)));
    });

    test('generates unique keys for 1000 rapid calls (collision resistance)', () {
      final keys = <String>{};
      for (int i = 0; i < 1000; i++) {
        keys.add(IdempotencyKeyGenerator.generate(
          taskId: 'task-$i',
          actionType: 'add',
          timestampMillis: DateTime.now().millisecondsSinceEpoch + i,
        ));
      }
      expect(keys.length, equals(1000));
    });
  });

  // ── Queue deduplication (SQLite in-memory) ──────────────────────────────

  group('SyncQueue deduplication', () {
    late Database db;

    setUpAll(() {
      // Use sqflite_common_ffi for desktop/unit test environment
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    });

    setUp(() async {
      db = await openDatabase(
        inMemoryDatabasePath,
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE sync_queue (
              id               TEXT PRIMARY KEY,
              action_type      TEXT NOT NULL,
              payload          TEXT NOT NULL,
              retry_count      INTEGER NOT NULL DEFAULT 0,
              created_at       INTEGER NOT NULL,
              idempotency_key  TEXT NOT NULL UNIQUE
            )
          ''');
        },
      );
    });

    tearDown(() async => await db.close());

    Future<void> insertItem(Database db, String id, String iKey) async {
      await db.insert(
        'sync_queue',
        {
          'id': id,
          'action_type': 'add',
          'payload': '{"id":"task-1"}',
          'retry_count': 0,
          'created_at': DateTime.now().millisecondsSinceEpoch,
          'idempotency_key': iKey,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    test('enqueuing same idempotency key twice results in one row', () async {
      const iKey = 'unique-key-abc';
      await insertItem(db, 'item-1', iKey);
      await insertItem(db, 'item-2', iKey); // duplicate — should be ignored

      final rows = await db.query('sync_queue');
      expect(rows.length, equals(1));
      expect(rows.first['id'], equals('item-1')); // first insert wins
    });

    test('different idempotency keys both get inserted', () async {
      await insertItem(db, 'item-1', 'key-alpha');
      await insertItem(db, 'item-2', 'key-beta');

      final rows = await db.query('sync_queue');
      expect(rows.length, equals(2));
    });

    test('queue is returned in FIFO order (created_at ASC)', () async {
      final now = DateTime.now().millisecondsSinceEpoch;

      await db.insert('sync_queue', {
        'id': 'item-b',
        'action_type': 'add',
        'payload': '{"id":"task-b"}',
        'retry_count': 0,
        'created_at': now + 100,
        'idempotency_key': 'key-b',
      });
      await db.insert('sync_queue', {
        'id': 'item-a',
        'action_type': 'add',
        'payload': '{"id":"task-a"}',
        'retry_count': 0,
        'created_at': now,
        'idempotency_key': 'key-a',
      });

      final rows = await db.query('sync_queue', orderBy: 'created_at ASC');
      expect(rows.first['id'], equals('item-a'));
      expect(rows.last['id'], equals('item-b'));
    });

    test('retry_count increments correctly', () async {
      await insertItem(db, 'item-1', 'key-retry');
      await db.rawUpdate(
        'UPDATE sync_queue SET retry_count = retry_count + 1 WHERE id = ?',
        ['item-1'],
      );
      await db.rawUpdate(
        'UPDATE sync_queue SET retry_count = retry_count + 1 WHERE id = ?',
        ['item-1'],
      );

      final rows = await db.query('sync_queue', where: 'id = ?', whereArgs: ['item-1']);
      expect(rows.first['retry_count'], equals(2));
    });

    test('dequeue removes the item', () async {
      await insertItem(db, 'item-del', 'key-del');
      await db.delete('sync_queue', where: 'id = ?', whereArgs: ['item-del']);

      final rows = await db.query('sync_queue');
      expect(rows, isEmpty);
    });
  });
}
