import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/widgets/state_view.dart';

import '../../domain/entities/leaderboard.dart';
import '../../domain/repositories/leaderboard_repository.dart';

class LeaderboardState extends Equatable {
  const LeaderboardState({
    this.status = ViewStatus.loading,
    this.leaderboard,
    this.live = false,
    this.failure,
  });

  final ViewStatus status;
  final Leaderboard? leaderboard;

  /// Vrai tant que le flux répond. Faux = « live indisponible » : on garde le
  /// dernier classement connu et on propose un rafraîchissement manuel.
  final bool live;
  final Failure? failure;

  @override
  List<Object?> get props => [status, leaderboard, live, failure];
}

/// Classement d'un quiz avec mise à jour automatique.
class LeaderboardCubit extends Cubit<LeaderboardState> {
  LeaderboardCubit(this._repository, this.quizId)
      : super(const LeaderboardState());

  final LeaderboardRepository _repository;
  final String quizId;

  StreamSubscription<Result<Leaderboard>>? _subscription;

  void start() {
    _subscription?.cancel();
    emit(const LeaderboardState());
    _subscription = _repository.watch(quizId).listen(_onUpdate);
  }

  void _onUpdate(Result<Leaderboard> result) {
    switch (result) {
      case Ok(:final value):
        emit(LeaderboardState(
          status: value.entries.isEmpty ? ViewStatus.empty : ViewStatus.content,
          leaderboard: value,
          live: true,
        ),);
      case Err(:final failure):
        final known = state.leaderboard;
        if (known == null) {
          emit(LeaderboardState(status: ViewStatus.error, failure: failure));
        } else {
          // Dernier classement conservé, live signalé comme indisponible.
          emit(LeaderboardState(
            status: state.status,
            leaderboard: known,
            live: false,
            failure: failure,
          ),);
        }
    }
  }

  /// Rafraîchissement manuel (bouton, ou secours quand le live est coupé).
  Future<void> refresh() async {
    final result = await _repository.fetch(quizId);
    _onUpdate(result);
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
