import 'package:dio/dio.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/failure_mapper.dart';
import 'package:quizarena/core/network/paginated.dart';
import '../../domain/entities/leaderboard_entry.dart';
import '../../domain/repositories/leaderboard_repository.dart';
import '../datasources/leaderboard_remote_datasource.dart';
import '../models/leaderboard_json.dart';

class LeaderboardRepositoryImpl implements LeaderboardRepository {
  LeaderboardRepositoryImpl(this._remote);
  final LeaderboardRemoteDataSource _remote;
  @override
  Future<Result<Paginated<LeaderboardEntry>>> getQuizLeaderboard(
    String quizId,
  ) async {
    try {
      return Ok(
        Paginated<LeaderboardEntry>.fromEnvelope(
          await _remote.getQuizLeaderboard(quizId),
          leaderboardEntryFromJson,
        ),
      );
    } on DioException catch (error) {
      return Err(mapDioException(error));
    }
  }
}
