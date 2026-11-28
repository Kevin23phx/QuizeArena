import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';

import '../../domain/entities/attempt.dart';
import '../../domain/entities/quiz_results.dart';
import '../../domain/repositories/attempt_repository.dart';
import '../../domain/repositories/quiz_results_repository.dart';
import 'demo_attempts_store.dart';

class InMemoryAttemptRepository implements AttemptRepository {
  InMemoryAttemptRepository(this._store);

  final DemoAttemptsStore _store;

  @override
  Future<Result<ActiveAttempt>> startAttempt(String quizId) =>
      _store.start(quizId);

  @override
  Future<Result<void>> saveAnswer({
    required String attemptId,
    required String questionId,
    required int choiceIndex,
  }) =>
      _store.saveAnswer(attemptId, questionId, choiceIndex);

  @override
  Future<Result<AttemptResult>> submitAttempt({
    required String attemptId,
    required Map<String, int> answers,
  }) =>
      _store.submit(attemptId, answers);

  @override
  Future<Result<AttemptResult>> getMyResult(String quizId) =>
      _store.myResult(quizId);
}

class InMemoryQuizResultsRepository implements QuizResultsRepository {
  InMemoryQuizResultsRepository(this._store);

  final DemoAttemptsStore _store;

  @override
  Future<Result<QuizResultsSummary>> getSummary(String quizId) =>
      _store.summary(quizId);

  @override
  Future<Result<Paginated<StudentScore>>> listStudents({
    required String quizId,
    required int page,
    required int limit,
    String? query,
  }) async {
    final result = await _store.students(quizId);
    switch (result) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        final needle = (query ?? '').toLowerCase();
        final filtered = [
          for (final s in value)
            if (needle.isEmpty || s.studentName.toLowerCase().contains(needle))
              s,
        ];
        final start = ((page - 1) * limit).clamp(0, filtered.length);
        final end = (start + limit).clamp(0, filtered.length);
        return Ok(Paginated<StudentScore>(
          items: filtered.sublist(start, end),
          page: page,
          limit: limit,
          total: filtered.length,
        ),);
    }
  }

  @override
  Future<Result<List<QuestionStat>>> listQuestionStats(String quizId) =>
      _store.questionStats(quizId);
}
