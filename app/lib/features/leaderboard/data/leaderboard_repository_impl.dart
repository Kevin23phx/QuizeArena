import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/request_guard.dart';

import '../domain/entities/leaderboard.dart';
import '../domain/repositories/leaderboard_repository.dart';
import 'leaderboard_json.dart';
import 'leaderboard_remote_datasource.dart';

/// Live par interrogation périodique (polling) : le contrat n'impose pas encore
/// de WebSocket/SSE. Quand l'API l'offrira, seul `watch` change : le reste de
/// l'app consomme déjà un Stream et n'est pas touché.
class LeaderboardRepositoryImpl implements LeaderboardRepository {
  LeaderboardRepositoryImpl(
    this._remote, {
    this.pollInterval = const Duration(seconds: 5),
  });

  final LeaderboardRemoteDataSource _remote;
  final Duration pollInterval;

  @override
  Future<Result<Leaderboard>> fetch(String quizId) => guardRequest(
        () async => leaderboardFromJson(await _remote.get(quizId)),
      );

  @override
  Stream<Result<Leaderboard>> watch(String quizId) async* {
    while (true) {
      yield await fetch(quizId);
      await Future<void>.delayed(pollInterval);
    }
  }
}
