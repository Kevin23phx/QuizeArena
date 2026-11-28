import 'package:go_router/go_router.dart';
import 'package:quizarena/features/quizzes/presentation/quiz_paths.dart';

import 'pages/leaderboard_page.dart';

final List<RouteBase> leaderboardRoutes = [
  GoRoute(
    path: QuizPaths.leaderboardPattern,
    builder: (_, state) =>
        LeaderboardPage(quizId: state.pathParameters['quizId']!),
  ),
];
