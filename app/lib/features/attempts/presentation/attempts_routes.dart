import 'package:go_router/go_router.dart';
import 'pages/attempt_page.dart';
import 'pages/attempt_start_page.dart';

final List<RouteBase> attemptsRoutes = [
  GoRoute(
    path: '/quizzes/:quizId/start',
    builder: (_, state) =>
        AttemptStartPage(quizId: state.pathParameters['quizId']!),
  ),
  GoRoute(
    path: '/attempts/:attemptId',
    builder: (_, state) =>
        AttemptPage(attemptId: state.pathParameters['attemptId']!),
  ),
];
