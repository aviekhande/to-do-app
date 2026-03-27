// lib/data/queue/sync_queue_item.dart
//
// Represents one pending operation in the offline write-queue.
// Rows are stored in SQLite and survive app restarts.

import 'dart:convert';

/// The three mutating operations the user can perform on a task.
enum QueueActionType {
  add,
  update,
  delete;

  static QueueActionType fromString(String value) {
    return QueueActionType.values.firstWhere((e) => e.name == value);
  }
}

class SyncQueueItem {
  final String id;                  // UUID of this queue row
  final QueueActionType actionType;
  final Map<String, dynamic> payload; // Serialized task data (or {id} for delete)
  final int retryCount;
  final int createdAt;              // epoch-millis for FIFO ordering
  final String idempotencyKey;      // SHA-256 hash(taskId:action:timestamp)

  const SyncQueueItem({
    required this.id,
    required this.actionType,
    required this.payload,
    required this.retryCount,
    required this.createdAt,
    required this.idempotencyKey,
  });

  // ── SQLite ─────────────────────────────────────────────────────────────────

  factory SyncQueueItem.fromSqlite(Map<String, dynamic> row) {
    return SyncQueueItem(
      id: row['id'] as String,
      actionType: QueueActionType.fromString(row['action_type'] as String),
      payload: jsonDecode(row['payload'] as String) as Map<String, dynamic>,
      retryCount: row['retry_count'] as int,
      createdAt: row['created_at'] as int,
      idempotencyKey: row['idempotency_key'] as String,
    );
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'action_type': actionType.name,
      'payload': jsonEncode(payload),
      'retry_count': retryCount,
      'created_at': createdAt,
      'idempotency_key': idempotencyKey,
    };
  }

  SyncQueueItem copyWith({int? retryCount}) {
    return SyncQueueItem(
      id: id,
      actionType: actionType,
      payload: payload,
      retryCount: retryCount ?? this.retryCount,
      createdAt: createdAt,
      idempotencyKey: idempotencyKey,
    );
  }
}
