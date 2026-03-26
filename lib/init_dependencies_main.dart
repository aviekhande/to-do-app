part of 'init_dependencies.dart';

final serviceLocator = GetIt.instance;

Future<void> initDependencies() async {
  // final sharedPreferences = await SharedPreferences.getInstance();

  // await Hive.initFlutter();

  // serviceLocator.registerLazySingleton<SharedPreferencesService>(
  //   () => SharedPreferencesService(sharedPreferences),
  // );
  // serviceLocator.registerLazySingleton(() => NetworkBloc());
  // serviceLocator.registerLazySingleton(() => Dio());

  serviceLocator.registerLazySingleton(() => AppRouter());

  // _initTimer();
  // // LOGIN INITIALIZE
  // _initLogin();
}
