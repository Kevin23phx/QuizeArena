import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';

import '../entities/course.dart';

abstract interface class CourseRepository {
  Future<Result<Paginated<Course>>> listCourses({
    required int page,
    required int limit,
  });
  Future<Result<Course>> createCourse({
    required String name,
    required String description,
  });
  Future<Result<Course>> updateCourse({
    required String courseId,
    required String name,
    required String description,
  });
  Future<Result<void>> joinCourse(String joinCode);
}
