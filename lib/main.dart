// lib/main.dart
//
// App entry point:
//  1. Initialize Firebase
//  2. Wire dependency graph (get_it)
//  3. Run SyncService to flush any queued offline ops
//  4. Start NetworkBloc to watch connectivity changes
//  5. Render app

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:todo_offline_first/core/logger/app_logger.dart';
import 'package:todo_offline_first/features/home/data/queue/sync_service.dart';
import 'package:todo_offline_first/init_dependencies/init_dependencies.dart.dart';
import 'package:todo_offline_first/core/common/bloc/network_bloc.dart';
import 'package:todo_offline_first/features/home/presentation/pages/task_list_page.dart';

import 'features/home/presentation/bloc/task_bloc.dart';
import 'features/home/presentation/bloc/task_event.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // 1. Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  AppLogger.i('Firebase initialized');

  // 2. Dependency graph
  await initDependencies();
  AppLogger.i('Dependencies wired');

  // 3. Flush any queued offline operations from the previous session
  //    (Requirement : queue survives app restart)
  await serviceLocator<SyncService>().processPendingQueue();

  // 4. Start network observation
  serviceLocator<NetworkBloc>().add(StartNetworkObservation());

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              serviceLocator<TaskBloc>()..add(const LoadTasksEvent()),
        ),
        BlocProvider.value(value: serviceLocator<NetworkBloc>()),
      ],
      child: const TodoApp(),
    ),
  );
}

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: serviceLocator<NetworkBloc>(),
      child: MaterialApp(
        title: 'ToDo',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          scaffoldBackgroundColor: const Color(0xFF0D1117),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF607BFF),
            brightness: Brightness.dark,
          ),
        ),
        home: const TaskListPage(),
      ),
    );
  }
}
