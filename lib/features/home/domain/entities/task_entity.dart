// lib/domain/entities/task_entity.dart
//
// Pure domain entity — no Flutter or data-layer imports.
// This is the object the UI and use-cases work with.

import 'package:equatable/equatable.dart';

class TaskEntity extends Equatable {
  final String id;
  final String title;
  final String description;
  final bool isCompleted;

  /// ISO-8601 UTC timestamp — used for Last-Write-Wins conflict resolution.
  final DateTime updatedAt;

  /// False until the task has been successfully persisted to Firebase.
  final bool isSynced;

  const TaskEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.isCompleted,
    required this.updatedAt,
    required this.isSynced,
  });

  TaskEntity copyWith({
    String? id,
    String? title,
    String? description,
    bool? isCompleted,
    DateTime? updatedAt,
    bool? isSynced,
  }) {
    return TaskEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      updatedAt: updatedAt ?? this.updatedAt,
      isSynced: isSynced ?? this.isSynced,
    );
  }

  @override
  List<Object?> get props => [id, title, description, isCompleted, updatedAt, isSynced];
}
