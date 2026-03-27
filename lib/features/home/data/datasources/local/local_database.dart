// lib/data/datasources/local/local_database.dart
//
// Single source of truth for all SQLite interactions.
//
// Schema:
//
//   tasks                          sync_queue
//   ──────────────────────────     ────────────────────────────────────────────
//   id            TEXT PK          id               TEXT PK
//   title         TEXT NOT NULL    action_type      TEXT NOT NULL  (add|update|delete)
//   description   TEXT NOT NULL    payload          TEXT NOT NULL  (JSON)
//   is_completed  INTEGER          retry_count      INTEGER DEFAULT 0
//   updated_at    INTEGER          created_at       INTEGER NOT NULL
//   is_synced     INTEGER          idempotency_key  TEXT NOT NULL UNIQUE

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:todo_offline_first/core/logger/app_logger.dart';

class LocalDatabase {
  LocalDatabase._();
  static final LocalDatabase instance = LocalDatabase._();

  static const _dbName = 'todo_offline.db';
  static const _dbVersion = 1;

  // Table names
  static const String tasksTable = 'tasks';
  static const String syncQueueTable = 'sync_queue';

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    AppLogger.i('Opening SQLite database at: $path');

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Create all tables on first launch.
  Future<void> _onCreate(Database db, int version) async {
    AppLogger.i('Creating SQLite schema (v$version)');

    await db.execute('''
      CREATE TABLE $tasksTable (
        id            TEXT PRIMARY KEY,
        title         TEXT NOT NULL,
        description   TEXT NOT NULL,
        is_completed  INTEGER NOT NULL DEFAULT 0,
        updated_at    INTEGER NOT NULL,
        is_synced     INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE $syncQueueTable (
        id               TEXT PRIMARY KEY,
        action_type      TEXT NOT NULL,
        payload          TEXT NOT NULL,
        retry_count      INTEGER NOT NULL DEFAULT 0,
        created_at       INTEGER NOT NULL,
        idempotency_key  TEXT NOT NULL UNIQUE
      )
    ''');

    // Index to quickly retrieve pending queue in FIFO order
    await db.execute('''
      CREATE INDEX idx_sync_queue_created_at
      ON $syncQueueTable (created_at ASC)
    ''');

    AppLogger.i('SQLite schema created successfully');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    AppLogger.i('Upgrading SQLite schema from v$oldVersion to v$newVersion');
    // Future migrations go here
  }

  // ── Tasks CRUD ─────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getAllTasks() async {
    final db = await database;
    return db.query(tasksTable, orderBy: 'updated_at DESC');
  }

  Future<Map<String, dynamic>?> getTaskById(String id) async {
    final db = await database;
    final rows = await db.query(tasksTable, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> insertTask(Map<String, dynamic> task) async {
    final db = await database;
    await db.insert(
      tasksTable,
      task,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateTask(Map<String, dynamic> task) async {
    final db = await database;
    await db.update(
      tasksTable,
      task,
      where: 'id = ?',
      whereArgs: [task['id']],
    );
  }

  Future<void> deleteTask(String id) async {
    final db = await database;
    await db.delete(tasksTable, where: 'id = ?', whereArgs: [id]);
  }

  /// Mark a task as synced (called after successful remote write).
  Future<void> markTaskSynced(String id) async {
    final db = await database;
    await db.update(
      tasksTable,
      {'is_synced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ── TTL / cache expiry ─────────────────────────────────────────────────────

  /// Deletes synced tasks that haven't been updated in [ttlMs] milliseconds.
  /// Default TTL = 5 minutes (bonus requirement).
  Future<int> evictExpiredCache({int ttlMs = 5 * 60 * 1000}) async {
    final db = await database;
    final cutoff = DateTime.now().millisecondsSinceEpoch - ttlMs;
    final count = await db.delete(
      tasksTable,
      where: 'is_synced = 1 AND updated_at < ?',
      whereArgs: [cutoff],
    );
    if (count > 0) AppLogger.i('Evicted $count expired cache entries');
    return count;
  }

  // ── Sync Queue CRUD ────────────────────────────────────────────────────────

  /// Returns all pending operations ordered oldest-first (FIFO).
  Future<List<Map<String, dynamic>>> getPendingQueue() async {
    final db = await database;
    return db.query(syncQueueTable, orderBy: 'created_at ASC');
  }

  Future<int> getPendingQueueCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as cnt FROM $syncQueueTable');
    return (result.first['cnt'] as int?) ?? 0;
  }

  /// Inserts a new queue item.
  /// Uses IGNORE conflict so duplicate idempotency keys are silently skipped —
  /// this is the deduplication guarantee.
  Future<void> enqueue(Map<String, dynamic> item) async {
    final db = await database;
    await db.insert(
      syncQueueTable,
      item,
      conflictAlgorithm: ConflictAlgorithm.ignore, // idempotency_key UNIQUE
    );
  }

  /// Increments the retry counter for a failed operation.
  Future<void> incrementRetry(String queueItemId) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE $syncQueueTable SET retry_count = retry_count + 1 WHERE id = ?',
      [queueItemId],
    );
  }

  /// Removes a successfully processed queue item.
  Future<void> dequeue(String queueItemId) async {
    final db = await database;
    await db.delete(syncQueueTable, where: 'id = ?', whereArgs: [queueItemId]);
  }

  Future<void> close() async {
    final db = _db;
    if (db != null) await db.close();
    _db = null;
  }
}
