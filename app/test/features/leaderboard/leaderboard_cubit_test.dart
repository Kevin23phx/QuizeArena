import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/widgets/state_view.dart';
import 'package:quizarena/features/leaderboard/domain/entities/leaderboard.dart';
import 'package:quizarena/features/leaderboard/domain/repositories/leaderboard_repository.dart';
import 'package:quizarena/features/leaderboard/presentation/bloc/leaderboard_cubit.dart';

class _FakeRepo implements LeaderboardRepository {
  final controller = StreamController<Result<Leaderboard>>();
  Result<Leaderboard> next = const Err(NetworkFailure());

  @override
  Future<Result<Leaderboard>> fetch(String quizId) async => next;

  @override
  Stream<Result<Leaderboard>> watch(String quizId) => controller.stream;
}

Leaderboard board(List<LeaderboardEntry> entries, {LeaderboardEntry? me}) =>
    Leaderboard(quizTitle: 'Quiz 1', maxScore: 20, entries: entries, me: me);

const a = LeaderboardEntry(
    rank: 1, studentId: 'a', displayName: 'Aminata S.', score: 18, isMe: false,);
const moi = LeaderboardEntry(
    rank: 5, studentId: 'me', displayName: 'Moi', score: 14, isMe: true,);

Future<void> pump() => Future<void>.delayed(Duration.zero);

void main() {
  late _FakeRepo repo;
  late LeaderboardCubit cubit;

  setUp(() {
    repo = _FakeRepo();
    cubit = LeaderboardCubit(repo, 'q1')..start();
  });

  tearDown(() async {
    await cubit.close();
    await repo.controller.close();
  });

  test('premier classement : contenu et live connecté', () async {
    repo.controller.add(Ok(board([a])));
    await pump();
    expect(cubit.state.status, ViewStatus.content);
    expect(cubit.state.live, isTrue);
  });

  test('mise à jour live : le nouveau classement remplace l\'ancien', () async {
    repo.controller.add(Ok(board([a])));
    await pump();
    repo.controller.add(Ok(board([a, moi])));
    await pump();
    expect(cubit.state.leaderboard!.entries.length, 2);
  });

  test('erreur au premier chargement : état erreur', () async {
    repo.controller.add(const Err(NetworkFailure()));
    await pump();
    expect(cubit.state.status, ViewStatus.error);
  });

  test('live coupé : dernier classement conservé, live=false', () async {
    repo.controller.add(Ok(board([a])));
    await pump();
    repo.controller.add(const Err(NetworkFailure()));
    await pump();
    expect(cubit.state.live, isFalse);
    expect(cubit.state.leaderboard, isNotNull);
    expect(cubit.state.status, ViewStatus.content);
  });

  test('rafraîchissement manuel rétablit le live', () async {
    repo.controller.add(Ok(board([a])));
    await pump();
    repo.controller.add(const Err(NetworkFailure()));
    await pump();
    repo.next = Ok(board([a, moi]));
    await cubit.refresh();
    expect(cubit.state.live, isTrue);
    expect(cubit.state.leaderboard!.entries.length, 2);
  });

  test('mon rang hors du top est affiché à part, sans doublon', () {
    expect(board([a], me: moi).meOutsideList, moi);
    expect(board([a, moi], me: moi).meOutsideList, isNull);
    expect(board([a]).meOutsideList, isNull);
  });
}
