import 'package:go_router/go_router.dart';
import 'package:quizarena/features/quizzes/presentation/quiz_paths.dart';

import 'pages/attempt_page.dart';
import 'pages/result_page.dart';
import 'pages/teacher_results_page.dart';

/// Routes de la feature attempts (`...attemptsRoutes` dans app_router.dart).
final List<RouteBase> attemptsRoutes = [
  GoRoute(
    path: QuizPaths.attemptPattern,
    builder: (_, state) => AttemptPage(quizId: state.pathParameters['quizId']!),
  ),
  GoRoute(
    path: QuizPaths.resultPattern,
    builder: (_, state) => ResultPage(quizId: state.pathParameters['quizId']!),
  ),
  GoRoute(
    path: QuizPaths.resultsPattern,
    builder: (_, state) =>
        TeacherResultsPage(quizId: state.pathParameters['quizId']!),
  ),
];
