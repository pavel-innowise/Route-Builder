import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/dio_client.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/idempotency_keys.dart';
import '../../data/datasources/routes_remote_data_source.dart';
import '../../data/repositories/routes_repository_impl.dart';
import '../../domain/repositories/routes_repository.dart';
import '../../domain/usecases/create_route.dart';
import '../../domain/usecases/notify_driver.dart';
import '../../domain/usecases/submit_route.dart';
import '../../data/datasources/photo_image_remote_data_source.dart';
import '../../data/datasources/photos_remote_data_source.dart';
import '../../data/repositories/photo_image_repository_impl.dart';
import '../../data/repositories/photos_repository_impl.dart';
import '../../domain/repositories/photo_image_repository.dart';
import '../../domain/repositories/photos_repository.dart';
import '../../domain/usecases/get_last_delivery_photos.dart';
import '../../domain/usecases/load_photo_image.dart';
import '../../presentation/providers/last_delivery_photos_provider.dart';
import '../../presentation/widgets/photo_tile.dart';
import '../../data/datasources/stops_remote_data_source.dart';
import '../../data/repositories/stops_repository_impl.dart';
import '../../domain/repositories/stops_repository.dart';
import '../../domain/usecases/get_stops_page.dart';
import '../../presentation/navigation/app_navigator.dart';
import '../../presentation/providers/instructions_draft_provider.dart';
import '../../presentation/providers/instructions_provider.dart';
import '../../presentation/providers/selection_provider.dart';
import '../../presentation/providers/stops_provider.dart';
import '../app.dart';
import '../router/app_router.dart';

final GetIt getIt = GetIt.instance;

/// Composition root (Constitution V). Pass [dio] or [repository] to replace
/// infrastructure in tests.
Future<void> configureDependencies({
  Dio? dio,
  StopsRepository? repository,
  RoutesRepository? routesRepository,
  PhotosRepository? photosRepository,
  PhotoImageRepository? photoImageRepository,
  IdempotencyKeys? keys,
}) async {
  await getIt.reset();

  // core
  getIt
    ..registerLazySingleton<Clock>(() => const SystemClock())
    ..registerLazySingleton<IdempotencyKeys>(
      () => keys ?? RandomIdempotencyKeys(),
    )
    ..registerLazySingleton<Dio>(() => dio ?? createDioClient());

  // data
  getIt
    ..registerLazySingleton<StopsRemoteDataSource>(
      () => StopsRemoteDataSource(getIt<Dio>()),
    )
    ..registerLazySingleton<StopsRepository>(
      () => repository ?? StopsRepositoryImpl(getIt<StopsRemoteDataSource>()),
    )
    ..registerLazySingleton<RoutesRemoteDataSource>(
      () => RoutesRemoteDataSource(getIt<Dio>()),
    )
    ..registerLazySingleton<RoutesRepository>(
      () =>
          routesRepository ??
          RoutesRepositoryImpl(getIt<RoutesRemoteDataSource>()),
    )
    ..registerLazySingleton<PhotosRemoteDataSource>(
      () => PhotosRemoteDataSource(getIt<Dio>()),
    )
    ..registerLazySingleton<PhotosRepository>(
      () =>
          photosRepository ??
          PhotosRepositoryImpl(getIt<PhotosRemoteDataSource>()),
    )
    ..registerLazySingleton<PhotoImageRemoteDataSource>(
      () => PhotoImageRemoteDataSource(getIt<Dio>()),
    )
    ..registerLazySingleton<PhotoImageRepository>(
      () =>
          photoImageRepository ??
          PhotoImageRepositoryImpl(getIt<PhotoImageRemoteDataSource>()),
    );

  // domain
  getIt
    ..registerFactory<GetStopsPage>(
      () => GetStopsPage(getIt<StopsRepository>()),
    )
    ..registerFactory<GetLastDeliveryPhotos>(
      () => GetLastDeliveryPhotos(getIt<PhotosRepository>()),
    )
    ..registerFactory<LoadPhotoImage>(
      () => LoadPhotoImage(getIt<PhotoImageRepository>()),
    )
    ..registerFactory<CreateRoute>(() => CreateRoute(getIt<RoutesRepository>()))
    ..registerFactory<NotifyDriver>(
      () => NotifyDriver(getIt<RoutesRepository>()),
    )
    ..registerFactory<SubmitRoute>(
      () => SubmitRoute(
        createRoute: getIt<CreateRoute>(),
        notifyDriver: getIt<NotifyDriver>(),
        keys: getIt<IdempotencyKeys>(),
        clock: getIt<Clock>(),
      ),
    );

  // presentation (Stops: one per screen; selection: one per session, see
  // RouteSession in app_router.dart)
  getIt
    ..registerFactory<StopsProvider>(
      () => StopsProvider(getIt<GetStopsPage>(), clock: getIt<Clock>()),
    )
    ..registerFactory<SelectionProvider>(
      () => SelectionProvider(getIt<AppNavigator>()),
    )
    ..registerFactory<LastDeliveryPhotosProvider>(
      () => LastDeliveryPhotosProvider(
        getIt<GetLastDeliveryPhotos>(),
        clock: getIt<Clock>(),
      ),
    )
    ..registerLazySingleton<PhotoImageFactory>(
      () => PhotoImageFactory.repository(getIt<LoadPhotoImage>()),
    );

  // navigation
  getIt
    ..registerLazySingleton<GoRouter>(
      () => createAppRouter((
        stops: () => getIt<StopsProvider>(),
        selection: () => getIt<SelectionProvider>(),
        draft: (selection) => InstructionsDraftProvider(selection),
        instructions: (selection, draft) => InstructionsProvider(
          selection: selection,
          draft: draft,
          navigator: getIt<AppNavigator>(),
          submitRoute: getIt<SubmitRoute>(),
          clock: getIt<Clock>(),
        ),
        photos: () => getIt<LastDeliveryPhotosProvider>(),
        photoImages: getIt<PhotoImageFactory>(),
      )),
    )
    ..registerLazySingleton<AppNavigator>(
      () => GoRouterAppNavigator(getIt<GoRouter>(), appMessengerKey),
    );
}
