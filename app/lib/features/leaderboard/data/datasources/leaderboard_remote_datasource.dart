import 'package:dio/dio.dart';

class LeaderboardRemoteDataSource {
  LeaderboardRemoteDataSource(this._dio);
  final Dio _dio;
  Future<Map<String, dynamic>> getQuizLeaderboard(String quizId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/quizzes/$quizId/leaderboard',
      queryParameters: {'page': 1, 'limit': 50},
    );
    return response.data!;
  }
}
