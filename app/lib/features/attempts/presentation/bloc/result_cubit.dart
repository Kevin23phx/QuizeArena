import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/widgets/state_view.dart';

import '../../domain/entities/attempt.dart';
import '../../domain/repositories/attempt_repository.dart';

class ResultState extends Equatable {
  const ResultState({
    this.status = ViewStatus.loading,
    this.result,
    this.failure,
  });

  final ViewStatus status;
  final AttemptResult? result;
  final Failure? failure;

  @override
  List<Object?> get props => [status, result, failure];
}

/// Résultat personnel : note et détail calculés par le serveur.
class ResultCubit extends Cubit<ResultState> {
  ResultCubit(this._repository, this.quizId) : super(const ResultState());

  final AttemptRepository _repository;
  final String quizId;

  Future<void> load() async {
    emit(const ResultState());
    final result = await _repository.getMyResult(quizId);
    switch (result) {
      case Ok(:final value):
        emit(ResultState(status: ViewStatus.content, result: value));
      case Err(:final failure):
        emit(ResultState(status: ViewStatus.error, failure: failure));
    }
  }
}
