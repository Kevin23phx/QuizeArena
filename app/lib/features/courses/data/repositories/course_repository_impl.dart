import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';
import 'package:quizarena/core/network/request_guard.dart';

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
    String? query,
  }) {
    return guardRequest(() async {
      final json = await _remote.list(page: page, limit: limit, query: query);
      return Paginated<Course>.fromEnvelope(json, courseFromJson);
    });
  }

  @override
  Future<Result<Course>> getCourse(String courseId) =>
      guardRequest(() async => courseFromJson(await _remote.get(courseId)));

  @override
  Future<Result<Course>> createCourse({
    required String name,
    String? description,
  }) {
    return guardRequest(() async {
      final body = createCourseToJson(name: name, description: description);
      return courseFromJson(await _remote.create(body));
    });
  }

  @override
  Future<Result<CourseMembership>> joinCourse(String joinCode) => guardRequest(
        () async => membershipFromJson(await _remote.join(joinCode)),
      );
}
