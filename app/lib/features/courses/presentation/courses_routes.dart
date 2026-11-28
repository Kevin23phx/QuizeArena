import 'package:go_router/go_router.dart';

import 'course_paths.dart';
import 'pages/course_detail_page.dart';
import 'pages/create_course_page.dart';
import 'pages/join_course_page.dart';

/// Routes de la feature courses (`...coursesRoutes` dans app_router.dart).
/// `join` et `new` AVANT `:courseId` (sinon capturés comme identifiant).
final List<RouteBase> coursesRoutes = [
  GoRoute(path: CoursePaths.join, builder: (_, __) => const JoinCoursePage()),
  GoRoute(
      path: CoursePaths.create, builder: (_, __) => const CreateCoursePage(),),
  GoRoute(
    path: CoursePaths.detailPattern,
    builder: (_, state) =>
        CourseDetailPage(courseId: state.pathParameters['courseId']!),
  ),
];
