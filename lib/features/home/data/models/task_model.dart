// lib/data/models/task_model.dart
//
// Data-layer model — knows how to serialize/deserialize from:
//   • SQLite rows (Map<String, dynamic>)
//   • Firestore documents (Map<String, dynamic>)
//
// Extends TaskEntity so repository code can use it as a domain object
// without extra mapping in most places.

import 'package:todo_offline_first/features/home/domain/entities/task_entity.dart';

class TaskModel extends TaskEntity {
  const TaskModel({
    required super.id,
    required super.title,
    required super.description,
    required super.isCompleted,
    required super.updatedAt,
    required super.isSynced,
  });

  // ── SQLite ─────────────────────────────────────────────────────────────────

  /// Column names mirror the DB schema in [LocalDatabase].
  factory TaskModel.fromSqlite(Map<String, dynamic> row) {
    return TaskModel(
      id: row['id'] as String,
      title: row['title'] as String,
      description: row['description'] as String,
      isCompleted: (row['is_completed'] as int) == 1,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
      isSynced: (row['is_synced'] as int) == 1,
    );
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'is_completed': isCompleted ? 1 : 0,
      'updated_at': updatedAt.millisecondsSinceEpoch,
      'is_synced': isSynced ? 1 : 0,
    };
  }

  // ── Firestore ──────────────────────────────────────────────────────────────

  factory TaskModel.fromFirestore(Map<String, dynamic> doc) {
    return TaskModel(
      id: doc['id'] as String,
      title: doc['title'] as String,
      description: doc['description'] as String,
      isCompleted: doc['isCompleted'] as bool,
      // Firestore stores timestamps as Timestamp objects; we accept millis too.
      updatedAt: doc['updatedAt'] is int
          ? DateTime.fromMillisecondsSinceEpoch(doc['updatedAt'] as int)
          : (doc['updatedAt'] as dynamic).toDate() as DateTime,
      isSynced: true, // If it came from remote it's already synced
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'isCompleted': isCompleted,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
    };
  }

  // ── Entity conversion ──────────────────────────────────────────────────────

  factory TaskModel.fromEntity(TaskEntity entity) {
    return TaskModel(
      id: entity.id,
      title: entity.title,
      description: entity.description,
      isCompleted: entity.isCompleted,
      updatedAt: entity.updatedAt,
      isSynced: entity.isSynced,
    );
  }

  @override
  TaskModel copyWith({
    String? id,
    String? title,
    String? description,
    bool? isCompleted,
    DateTime? updatedAt,
    bool? isSynced,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      updatedAt: updatedAt ?? this.updatedAt,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}
