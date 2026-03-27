// lib/di/injection_container.dart
//
// Single place that wires the entire dependency graph.
// Using get_it as a service locator.
//
// Registration order matters: register dependencies before dependents.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get_it/get_it.dart';

import 'package:todo_offline_first/core/network/network_info.dart';
import 'package:todo_offline_first/features/home/data/datasources/local/local_database.dart';
import 'package:todo_offline_first/features/home/data/datasources/local/task_local_datasource.dart';
import 'package:todo_offline_first/features/home/data/datasources/remote/task_remote_datasource.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_metrics.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_service.dart';
import 'package:todo_offline_first/features/home/data/repositories/task_repository_impl.dart';
import 'package:todo_offline_first/features/home/domain/repositories/task_repository.dart';
import 'package:todo_offline_first/features/home/domain/usecases/task_usecases.dart';
import 'package:todo_offline_first/features/home/presentation/bloc/network_bloc.dart';
import 'package:todo_offline_first/features/home/presentation/bloc/task_bloc.dart';

final serviceLocator = GetIt.instance;

Future<void> initDependencies() async {
  // ── External ─────────────────────────────────────────────────────────────
  serviceLocator.registerLazySingleton<FirebaseFirestore>(() => FirebaseFirestore.instance);
  serviceLocator.registerLazySingleton<Connectivity>(() => Connectivity());

  // ── Core ──────────────────────────────────────────────────────────────────
  serviceLocator.registerLazySingleton<NetworkInfo>(
    () => NetworkInfoImpl(serviceLocator<Connectivity>()),
  );

  // ── Data layer ────────────────────────────────────────────────────────────
  serviceLocator.registerLazySingleton<LocalDatabase>(() => LocalDatabase.instance);

  serviceLocator.registerLazySingleton<TaskLocalDataSource>(
    () => TaskLocalDataSourceImpl(serviceLocator<LocalDatabase>()),
  );

  serviceLocator.registerLazySingleton<TaskRemoteDataSource>(
    () => TaskRemoteDataSourceImpl(serviceLocator<FirebaseFirestore>()),
  );

  serviceLocator.registerLazySingleton<SyncMetrics>(() => SyncMetrics.instance);

  serviceLocator.registerLazySingleton<SyncService>(
    () => SyncService(
      local: serviceLocator<TaskLocalDataSource>(),
      remote: serviceLocator<TaskRemoteDataSource>(),
      metrics: serviceLocator<SyncMetrics>(),
    ),
  );

  // ── Domain layer ──────────────────────────────────────────────────────────
  serviceLocator.registerLazySingleton<TaskRepository>(
    () => TaskRepositoryImpl(
      local: serviceLocator<TaskLocalDataSource>(),
      remote: serviceLocator<TaskRemoteDataSource>(),
    ),
  );

  serviceLocator.registerLazySingleton(() => GetLocalTasksUseCase(serviceLocator<TaskRepository>()));
  serviceLocator.registerLazySingleton(() => AddTaskUseCase(serviceLocator<TaskRepository>()));
  serviceLocator.registerLazySingleton(() => UpdateTaskUseCase(serviceLocator<TaskRepository>()));
  serviceLocator.registerLazySingleton(() => DeleteTaskUseCase(serviceLocator<TaskRepository>()));
  serviceLocator.registerLazySingleton(() => SyncFromRemoteUseCase(serviceLocator<TaskRepository>()));

  // ── Presentation layer ────────────────────────────────────────────────────
  // Blocs are factories so each screen gets a fresh instance when needed,
  // but SyncService is shared (singleton).
  serviceLocator.registerFactory(
    () => TaskBloc(
      getLocalTasks: serviceLocator<GetLocalTasksUseCase>(),
      addTask: serviceLocator<AddTaskUseCase>(),
      updateTask: serviceLocator<UpdateTaskUseCase>(),
      deleteTask: serviceLocator<DeleteTaskUseCase>(),
      syncFromRemote: serviceLocator<SyncFromRemoteUseCase>(),
      syncService: serviceLocator<SyncService>(),
    ),
  );

  serviceLocator.registerLazySingleton(
    () => NetworkBloc(
      networkInfo: serviceLocator<NetworkInfo>(),
      syncService: serviceLocator<SyncService>(),
    ),
  );
}
