import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';

import '../entities/quiz_results.dart';

/// Résultats d'un quiz côté ENSEIGNANT propriétaire (403/404 sinon).
abstract interface class QuizResultsRepository {
  Future<Result<QuizResultsSummary>> getSummary(String quizId);

  Future<Result<Paginated<StudentScore>>> listStudents({
    required String quizId,
    required int page,
    required int limit,
    String? query,
  });

  Future<Result<List<QuestionStat>>> listQuestionStats(String quizId);
}
