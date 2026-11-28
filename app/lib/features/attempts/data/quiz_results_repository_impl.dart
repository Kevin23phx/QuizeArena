import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';
import 'package:quizarena/core/network/request_guard.dart';

import '../domain/entities/quiz_results.dart';
import '../domain/repositories/quiz_results_repository.dart';
import 'attempt_remote_datasource.dart';
import 'attempts_json.dart';

class QuizResultsRepositoryImpl implements QuizResultsRepository {
  QuizResultsRepositoryImpl(this._remote);

  final AttemptRemoteDataSource _remote;

  @override
  Future<Result<QuizResultsSummary>> getSummary(String quizId) =>
      guardRequest(() async => summaryFromJson(await _remote.summary(quizId)));

  @override
  Future<Result<Paginated<StudentScore>>> listStudents({
    required String quizId,
    required int page,
    required int limit,
    String? query,
  }) {
    return guardRequest(() async {
      final json = await _remote.students(
        quizId: quizId,
        page: page,
        limit: limit,
        query: query,
      );
      return Paginated<StudentScore>.fromEnvelope(json, studentScoreFromJson);
    });
  }

  @override
  Future<Result<List<QuestionStat>>> listQuestionStats(String quizId) =>
      guardRequest(() async {
        final raw = await _remote.questionStats(quizId);
        return [
          for (final e in raw) questionStatFromJson(e as Map<String, dynamic>),
        ];
      });
}
