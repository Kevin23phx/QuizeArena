import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';
import '../entities/leaderboard_entry.dart';

abstract interface class LeaderboardRepository {
  Future<Result<Paginated<LeaderboardEntry>>> getQuizLeaderboard(String quizId);
}
