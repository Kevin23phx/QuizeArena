import 'package:dio/dio.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/failure_mapper.dart';
import 'package:quizarena/core/network/paginated.dart';

import '../../domain/entities/course.dart';
import '../../domain/repositories/course_repository.dart';
import '../datasources/course_remote_datasource.dart';
import '../models/course_json.dart';

class CourseRepositoryImpl implements CourseRepository {
  CourseRepositoryImpl(this._remote);
  final CourseRemoteDataSource _remote;

  @override
  Future<Result<Paginated<Course>>> listCourses({
    required int page,
    required int limit,
  }) async {
    try {
      final json = await _remote.listCourses(page: page, limit: limit);
      return Ok(Paginated<Course>.fromEnvelope(json, courseFromJson));
    } on DioException catch (error) {
      return Err(mapDioException(error));
    }
  }

  @override
  Future<Result<Course>> createCourse({
    required String name,
    required String description,
  }) async {
    try {
      final json = await _remote.createCourse(
        name: name,
        description: description,
      );
      return Ok(courseFromJson(json['data'] as Map<String, dynamic>));
    } on DioException catch (error) {
      return Err(mapDioException(error));
    }
  }

  @override
  Future<Result<Course>> updateCourse({
    required String courseId,
    required String name,
    required String description,
  }) async {
    try {
      final json = await _remote.updateCourse(
        courseId: courseId,
        name: name,
        description: description,
      );
      return Ok(courseFromJson(json['data'] as Map<String, dynamic>));
    } on DioException catch (error) {
      return Err(mapDioException(error));
    }
  }

  @override
  Future<Result<void>> joinCourse(String joinCode) async {
    try {
      await _remote.joinCourse(joinCode);
      return const Ok(null);
    } on DioException catch (error) {
      return Err(mapDioException(error));
    }
  }
}
