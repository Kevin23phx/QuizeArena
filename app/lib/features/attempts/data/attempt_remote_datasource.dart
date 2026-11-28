import 'package:dio/dio.dart';

import 'attempts_json.dart';

/// Appels HTTP bruts. Chemins relatifs au préfixe /api/v1.
class AttemptRemoteDataSource {
  AttemptRemoteDataSource(this._dio);

  final Dio _dio;

  Map<String, dynamic> _data(Response<Map<String, dynamic>> res) =>
      res.data!['data'] as Map<String, dynamic>;

  /// 201 (nouvelle) ou 200 (reprise) : les deux sont des succès.
  Future<Map<String, dynamic>> start(String quizId) async =>
      _data(await _dio.post<Map<String, dynamic>>('/quizzes/$quizId/attempts'));

  Future<void> saveAnswer(String attemptId, String questionId, int choice) =>
      _dio.put<void>(
        '/attempts/$attemptId/answers/$questionId',
        data: {'choiceIndex': choice},
      );

  Future<Map<String, dynamic>> submit(
    String attemptId,
    Map<String, int> answers,
  ) async =>
      _data(await _dio.post<Map<String, dynamic>>(
        '/attempts/$attemptId/submit',
        data: submitBody(answers),
      ),);

  Future<Map<String, dynamic>> myResult(String quizId) async => _data(
        await _dio
            .get<Map<String, dynamic>>('/quizzes/$quizId/attempts/me/result'),
      );

  // --- enseignant ---

  Future<Map<String, dynamic>> summary(String quizId) async => _data(
        await _dio
            .get<Map<String, dynamic>>('/quizzes/$quizId/results/summary'),
      );

  /// Enveloppe { data, meta } pour Paginated.fromEnvelope.
  Future<Map<String, dynamic>> students({
    required String quizId,
    required int page,
    required int limit,
    String? query,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/quizzes/$quizId/results',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (query != null && query.isNotEmpty) 'q': query,
      },
    );
    return res.data!;
  }

  Future<List<dynamic>> questionStats(String quizId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/quizzes/$quizId/results/questions',
    );
    return res.data!['data'] as List<dynamic>;
  }
}
