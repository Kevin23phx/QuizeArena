import 'package:go_router/go_router.dart';
import 'pages/leaderboard_page.dart';

final List<RouteBase> leaderboardRoutes = [
  GoRoute(
    path: '/quizzes/:quizId/leaderboard',
    builder: (_, state) =>
        LeaderboardPage(quizId: state.pathParameters['quizId']!),
  ),
];
