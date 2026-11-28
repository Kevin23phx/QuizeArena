import 'package:dio/dio.dart';

class AttemptRemoteDataSource {
  AttemptRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Map<String, dynamic>> start(String quizId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/quizzes/$quizId/attempts',
    );
    return response.data!['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> get(String attemptId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/attempts/$attemptId',
    );
    return response.data!['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> submit({
    required String attemptId,
    required String questionId,
    required int selectedOptionIndex,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/attempts/$attemptId/answers',
      data: {
        'questionId': questionId,
        'selectedOptionIndex': selectedOptionIndex,
      },
    );
    return response.data!['data'] as Map<String, dynamic>;
  }
}
