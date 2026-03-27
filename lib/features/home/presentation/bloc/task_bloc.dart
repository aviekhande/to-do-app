// lib/presentation/bloc/task_bloc.dart
//
// Single-file bloc with Events, States, and Bloc all in one file.
// No "part of" directives needed this way.

import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import 'package:todo_offline_first/core/logger/app_logger.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_service.dart';
import 'package:todo_offline_first/features/home/domain/entities/task_entity.dart';
import 'package:todo_offline_first/features/home/domain/usecases/task_usecases.dart';

// ─────────────────────────────────────────────────────────────────────────────
// EVENTS
// ─────────────────────────────────────────────────────────────────────────────

abstract class TaskEvent extends Equatable {
  const TaskEvent();
  @override
  List<Object?> get props => [];
}

class LoadTasksEvent extends TaskEvent {
  const LoadTasksEvent();
}

class AddTaskEvent extends TaskEvent {
  final String title;
  final String description;
  const AddTaskEvent({required this.title, required this.description});
  @override
  List<Object?> get props => [title, description];
}

class ToggleTaskEvent extends TaskEvent {
  final TaskEntity task;
  const ToggleTaskEvent(this.task);
  @override
  List<Object?> get props => [task];
}

class UpdateTaskEvent extends TaskEvent {
  final TaskEntity task;
  const UpdateTaskEvent(this.task);
  @override
  List<Object?> get props => [task];
}

class DeleteTaskEvent extends TaskEvent {
  final String taskId;
  const DeleteTaskEvent(this.taskId);
  @override
  List<Object?> get props => [taskId];
}

class TasksSyncedEvent extends TaskEvent {
  final List<TaskEntity> tasks;
  const TasksSyncedEvent(this.tasks);
  @override
  List<Object?> get props => [tasks];
}

// ─────────────────────────────────────────────────────────────────────────────
// STATES
// ─────────────────────────────────────────────────────────────────────────────

abstract class TaskState extends Equatable {
  const TaskState();
  @override
  List<Object?> get props => [];
}

class TaskInitial extends TaskState {}

class TaskLoaded extends TaskState {
  final List<TaskEntity> tasks;
  final bool isSyncing;
  final String? errorMessage;

  const TaskLoaded({
    required this.tasks,
    this.isSyncing = false,
    this.errorMessage,
  });

  TaskLoaded copyWith({
    List<TaskEntity>? tasks,
    bool? isSyncing,
    String? errorMessage,
  }) {
    return TaskLoaded(
      tasks: tasks ?? this.tasks,
      isSyncing: isSyncing ?? this.isSyncing,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [tasks, isSyncing, errorMessage];
}

class TaskError extends TaskState {
  final String message;
  const TaskError(this.message);
  @override
  List<Object?> get props => [message];
}

// ─────────────────────────────────────────────────────────────────────────────
// BLOC
// ─────────────────────────────────────────────────────────────────────────────

class TaskBloc extends Bloc<TaskEvent, TaskState> {
  final GetLocalTasksUseCase _getLocalTasks;
  final AddTaskUseCase _addTask;
  final UpdateTaskUseCase _updateTask;
  final DeleteTaskUseCase _deleteTask;
  final SyncFromRemoteUseCase _syncFromRemote;
  final SyncService _syncService;
  StreamSubscription? _syncSubscription;

  static const _uuid = Uuid();

  TaskBloc({
    required GetLocalTasksUseCase getLocalTasks,
    required AddTaskUseCase addTask,
    required UpdateTaskUseCase updateTask,
    required DeleteTaskUseCase deleteTask,
    required SyncFromRemoteUseCase syncFromRemote,
    required SyncService syncService,
  })  : _getLocalTasks = getLocalTasks,
        _addTask = addTask,
        _updateTask = updateTask,
        _deleteTask = deleteTask,
        _syncFromRemote = syncFromRemote,
        _syncService = syncService,
        super(TaskInitial()) {
    on<LoadTasksEvent>(_onLoad);
    on<AddTaskEvent>(_onAdd);
    on<ToggleTaskEvent>(_onToggle);
    on<UpdateTaskEvent>(_onUpdate);
    on<DeleteTaskEvent>(_onDelete);
    on<TasksSyncedEvent>(_onSynced);

    // Listen for background sync completions to refresh UI
    _syncSubscription = _syncService.onTaskSynced.listen((taskId) {
      add(const LoadTasksEvent());
    });
  }

  @override
  Future<void> close() {
    _syncSubscription?.cancel();
    return super.close();
  }

  Future<void> _onLoad(LoadTasksEvent event, Emitter<TaskState> emit) async {
    try {
      AppLogger.i('[BLOC] LoadTasksEvent received');

      // 1. Instant local data
      final localTasks = await _getLocalTasks();
      emit(TaskLoaded(tasks: localTasks, isSyncing: true));
      AppLogger.i('[BLOC] Loaded ${localTasks.length} tasks from SQLite');

      // 2. Flush offline queue (non-blocking background op)
      _syncService.processPendingQueue().then((_) {
        AppLogger.i('[BLOC] Background queue flush done');
      }).catchError((Object e) {
        AppLogger.e('[BLOC] Background queue flush error', error: e);
      });

      // 3. Pull & merge from Firestore
      final remoteTasks = await _syncFromRemote();
      emit(TaskLoaded(tasks: remoteTasks, isSyncing: false));
      AppLogger.i('[BLOC] Remote sync complete — ${remoteTasks.length} tasks');
    } catch (e, st) {
      AppLogger.e('[BLOC] Load failed', error: e, stackTrace: st);
      if (state is TaskLoaded) {
        emit((state as TaskLoaded).copyWith(
          isSyncing: false,
          errorMessage: 'Remote sync failed — showing cached data',
        ));
      } else {
        emit(TaskError(e.toString()));
      }
    }
  }

  Future<void> _onAdd(AddTaskEvent event, Emitter<TaskState> emit) async {
    AppLogger.i('[BLOC] AddTaskEvent: "${event.title}"');

    final newTask = TaskEntity(
      id: _uuid.v4(),
      title: event.title,
      description: event.description,
      isCompleted: false,
      updatedAt: DateTime.now().toUtc(),
      isSynced: false,
    );

    // Optimistic insert
    if (state is TaskLoaded) {
      final current = (state as TaskLoaded).tasks;
      emit(TaskLoaded(tasks: [newTask, ...current]));
    }

    try {
      await _addTask(newTask);
      _syncService.processPendingQueue().ignore();
    } catch (e) {
      AppLogger.e('[BLOC] Add failed — rolling back', error: e);
      add(const LoadTasksEvent());
    }
  }

  Future<void> _onToggle(ToggleTaskEvent event, Emitter<TaskState> emit) async {
    final updated = event.task.copyWith(
      isCompleted: !event.task.isCompleted,
      updatedAt: DateTime.now().toUtc(),
      isSynced: false,
    );

    if (state is TaskLoaded) {
      final tasks = (state as TaskLoaded).tasks;
      emit(TaskLoaded(
        tasks: tasks.map((t) => t.id == updated.id ? updated : t).toList(),
      ));
    }

    try {
      await _updateTask(updated);
      _syncService.processPendingQueue().ignore();
    } catch (e) {
      AppLogger.e('[BLOC] Toggle failed — rolling back', error: e);
      add(const LoadTasksEvent());
    }
  }

  Future<void> _onUpdate(UpdateTaskEvent event, Emitter<TaskState> emit) async {
    AppLogger.i('[BLOC] UpdateTaskEvent: ${event.task.id}');

    if (state is TaskLoaded) {
      final tasks = (state as TaskLoaded).tasks;
      emit(TaskLoaded(
        tasks: tasks.map((t) => t.id == event.task.id ? event.task : t).toList(),
      ));
    }

    try {
      await _updateTask(event.task);
      _syncService.processPendingQueue().ignore();
    } catch (e) {
      AppLogger.e('[BLOC] Update failed — rolling back', error: e);
      add(const LoadTasksEvent());
    }
  }

  Future<void> _onDelete(DeleteTaskEvent event, Emitter<TaskState> emit) async {
    AppLogger.i('[BLOC] DeleteTaskEvent: ${event.taskId}');

    if (state is TaskLoaded) {
      final tasks = (state as TaskLoaded).tasks;
      emit(TaskLoaded(
        tasks: tasks.where((t) => t.id != event.taskId).toList(),
      ));
    }

    try {
      await _deleteTask(event.taskId);
      _syncService.processPendingQueue().ignore();
    } catch (e) {
      AppLogger.e('[BLOC] Delete failed — rolling back', error: e);
      add(const LoadTasksEvent());
    }
  }

  Future<void> _onSynced(TasksSyncedEvent event, Emitter<TaskState> emit) async {
    if (state is TaskLoaded) {
      emit((state as TaskLoaded).copyWith(tasks: event.tasks));
    }
  }
}
