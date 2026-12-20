import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/dio_client.dart';
import '../../core/utils/clock.dart';
import '../../data/datasources/stops_remote_data_source.dart';
import '../../data/repositories/stops_repository_impl.dart';
import '../../domain/repositories/stops_repository.dart';
import '../../domain/usecases/get_stops_page.dart';
import '../../presentation/navigation/app_navigator.dart';
import '../../presentation/providers/selection_provider.dart';
import '../../presentation/providers/stops_provider.dart';
import '../router/app_router.dart';

final GetIt getIt = GetIt.instance;

/// Composition root (Constitution V). Pass [dio] or [repository] to replace
/// infrastructure in tests.
Future<void> configureDependencies({
  Dio? dio,
  StopsRepository? repository,
}) async {
  await getIt.reset();

  // core
  getIt
    ..registerLazySingleton<Clock>(() => const SystemClock())
    ..registerLazySingleton<Dio>(() => dio ?? createDioClient());

  // data
  getIt
    ..registerLazySingleton<StopsRemoteDataSource>(
      () => StopsRemoteDataSource(getIt<Dio>()),
    )
    ..registerLazySingleton<StopsRepository>(
      () => repository ?? StopsRepositoryImpl(getIt<StopsRemoteDataSource>()),
    );

  // domain
  getIt.registerFactory<GetStopsPage>(
    () => GetStopsPage(getIt<StopsRepository>()),
  );

  // presentation (one instance per Stops screen)
  getIt
    ..registerFactory<StopsProvider>(
      () => StopsProvider(getIt<GetStopsPage>(), clock: getIt<Clock>()),
    )
    ..registerFactory<SelectionProvider>(
      () => SelectionProvider(getIt<AppNavigator>()),
    );

  // navigation
  getIt
    ..registerLazySingleton<GoRouter>(
      () => createAppRouter((
        stops: () => getIt<StopsProvider>(),
        selection: () => getIt<SelectionProvider>(),
      )),
    )
    ..registerLazySingleton<AppNavigator>(
      () => GoRouterAppNavigator(getIt<GoRouter>()),
    );
}
