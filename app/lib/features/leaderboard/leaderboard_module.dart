import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'data/datasources/leaderboard_remote_datasource.dart';
import 'data/repositories/leaderboard_repository_impl.dart';
import 'domain/repositories/leaderboard_repository.dart';
import 'presentation/cubit/leaderboard_cubit.dart';

void registerLeaderboardModule(GetIt sl) {
  sl.registerLazySingleton<LeaderboardRepository>(
    () => LeaderboardRepositoryImpl(LeaderboardRemoteDataSource(sl<Dio>())),
  );
  sl.registerFactoryParam<LeaderboardCubit, String, void>(
    (quizId, _) => LeaderboardCubit(sl<LeaderboardRepository>(), quizId),
  );
}
