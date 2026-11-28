import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/features/attempts/data/demo/demo_attempts_store.dart';

import '../domain/entities/leaderboard.dart';
import '../domain/repositories/leaderboard_repository.dart';

/// DÉMONSTRATION : classement du store partagé ; toutes les 4 s un nouvel
/// étudiant « soumet », pour montrer la mise à jour automatique.
class InMemoryLeaderboardRepository implements LeaderboardRepository {
  InMemoryLeaderboardRepository(
    this._store, {
    this.interval = const Duration(seconds: 4),
  });

  final DemoAttemptsStore _store;
  final Duration interval;

  static const _topSize = 3;

  @override
  Future<Result<Leaderboard>> fetch(String quizId) async {
    final result = await _store.board(quizId);
    switch (result) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        LeaderboardEntry toEntry(DemoRow r) => LeaderboardEntry(
              rank: r.rank,
              studentId: r.id,
              displayName: r.name,
              score: r.score,
              isMe: r.isMe,
            );
        final all = value.rows.map(toEntry).toList();
        final me = all.where((e) => e.isMe).firstOrNull;
        return Ok(Leaderboard(
          quizTitle: value.quizTitle,
          maxScore: value.maxScore,
          entries: all.take(_topSize + 3).toList(),
          me: me,
        ),);
    }
  }

  @override
  Stream<Result<Leaderboard>> watch(String quizId) async* {
    while (true) {
      yield await fetch(quizId);
      await Future<void>.delayed(interval);
      _store.simulateSubmission(quizId);
    }
  }
}
