import 'package:dio/dio.dart';

class CourseRemoteDataSource {
  CourseRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Map<String, dynamic>> listCourses({
    required int page,
    required int limit,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/courses',
      queryParameters: {'page': page, 'limit': limit},
    );
    return response.data!;
  }

  Future<Map<String, dynamic>> createCourse({
    required String name,
    required String description,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/courses',
      data: {'name': name, 'description': description},
    );
    return response.data!;
  }

  Future<Map<String, dynamic>> updateCourse({
    required String courseId,
    required String name,
    required String description,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/courses/$courseId',
      data: {'name': name, 'description': description},
    );
    return response.data!;
  }

  Future<void> joinCourse(String joinCode) async {
    await _dio.post<void>('/courses/join', data: {'joinCode': joinCode});
  }
}
