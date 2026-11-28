import 'package:get_it/get_it.dart';
import 'package:dio/dio.dart';

import 'data/datasources/attempt_remote_datasource.dart';
import 'data/repositories/attempt_repository_impl.dart';
import 'domain/repositories/attempt_repository.dart';
import 'presentation/cubit/attempt_cubit.dart';

/// Enregistrement DI de la feature `attempts` (propriétaire : Membre 4).
///
/// Ordre conseillé : datasource -> repository (type du contrat domain) ->
/// usecases -> BLoC/Cubit en `registerFactory` (un état neuf par écran).
/// Dio, TokenStorage et SessionCubit sont déjà disponibles via `sl`.
void registerAttemptsModule(GetIt sl) {
  sl.registerLazySingleton<AttemptRepository>(
    () => AttemptRepositoryImpl(AttemptRemoteDataSource(sl<Dio>())),
  );
  sl.registerFactoryParam<AttemptCubit, String, void>(
    (attemptId, _) => AttemptCubit(sl<AttemptRepository>(), attemptId),
  );
}
