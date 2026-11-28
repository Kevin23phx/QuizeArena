import 'package:dio/dio.dart';

class LeaderboardRemoteDataSource {
  LeaderboardRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> get(String quizId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/quizzes/$quizId/leaderboard',
    );
    return res.data!['data'] as Map<String, dynamic>;
  }
}
