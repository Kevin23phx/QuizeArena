import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../attempts/data/demo/demo_attempts_store.dart';
import 'data/in_memory_leaderboard_repository.dart';
import 'data/leaderboard_remote_datasource.dart';
import 'data/leaderboard_repository_impl.dart';
import 'domain/repositories/leaderboard_repository.dart';
import 'presentation/bloc/leaderboard_cubit.dart';

/// Activation des données de démonstration.
const _useFakeData = bool.fromEnvironment('USE_FAKE_DATA');

/// Enregistrement des dépendances de la fonctionnalité Leaderboard.
void registerLeaderboardModule(GetIt sl) {
  // Source distante utilisée en mode API.
  sl.registerLazySingleton<LeaderboardRemoteDataSource>(
    () => LeaderboardRemoteDataSource(sl<Dio>()),
  );

  // Repository du classement.
  // En mode démonstration, il utilise le même store que Attempts.
  sl.registerLazySingleton<LeaderboardRepository>(
    () => _useFakeData
        ? InMemoryLeaderboardRepository(sl<DemoAttemptsStore>())
        : LeaderboardRepositoryImpl(sl<LeaderboardRemoteDataSource>()),
  );

  // Cubit du classement.
  sl.registerFactoryParam<LeaderboardCubit, String, void>(
    (quizId, _) => LeaderboardCubit(
      sl<LeaderboardRepository>(),
      quizId,
    ),
  );
}
