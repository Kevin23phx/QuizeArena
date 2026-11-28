import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/widgets/state_view.dart';

import '../../domain/entities/quiz_results.dart';
import '../../domain/repositories/quiz_results_repository.dart';

class QuestionStatsState extends Equatable {
  const QuestionStatsState({
    this.status = ViewStatus.loading,
    this.stats = const [],
    this.failure,
  });

  final ViewStatus status;
  final List<QuestionStat> stats;
  final Failure? failure;

  @override
  List<Object?> get props => [status, stats, failure];
}

/// Onglet « Par question » : taux de réussite de chaque question.
class QuestionStatsCubit extends Cubit<QuestionStatsState> {
  QuestionStatsCubit(this._repository, this.quizId)
      : super(const QuestionStatsState());

  final QuizResultsRepository _repository;
  final String quizId;

  Future<void> load() async {
    emit(const QuestionStatsState());
    final result = await _repository.listQuestionStats(quizId);
    switch (result) {
      case Ok(:final value):
        emit(QuestionStatsState(
          status: value.isEmpty ? ViewStatus.empty : ViewStatus.content,
          stats: value,
        ),);
      case Err(:final failure):
        emit(QuestionStatsState(status: ViewStatus.error, failure: failure));
    }
  }
}
