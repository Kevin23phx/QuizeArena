import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';
import '../../domain/entities/leaderboard_entry.dart';
import '../../domain/repositories/leaderboard_repository.dart';

enum LeaderboardStatus { loading, empty, error, content }

class LeaderboardState {
  const LeaderboardState({
    this.status = LeaderboardStatus.loading,
    this.entries = const [],
    this.failure,
  });
  final LeaderboardStatus status;
  final List<LeaderboardEntry> entries;
  final Failure? failure;
}

class LeaderboardCubit extends Cubit<LeaderboardState> {
  LeaderboardCubit(this._repository, this.quizId)
      : super(const LeaderboardState());
  final LeaderboardRepository _repository;
  final String quizId;
  Future<void> load() async {
    emit(const LeaderboardState());
    final result = await _repository.getQuizLeaderboard(quizId);
    switch (result) {
      case Ok<Paginated<LeaderboardEntry>>(:final value):
        emit(
          LeaderboardState(
            status: value.items.isEmpty
                ? LeaderboardStatus.empty
                : LeaderboardStatus.content,
            entries: value.items,
          ),
        );
      case Err<Paginated<LeaderboardEntry>>(:final failure):
        emit(
          LeaderboardState(status: LeaderboardStatus.error, failure: failure),
        );
    }
  }
}
