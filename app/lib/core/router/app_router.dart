import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../features/attempts/presentation/attempts_routes.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/courses/presentation/courses_routes.dart';
import '../../features/courses/presentation/pages/home_page.dart';
import '../../features/leaderboard/presentation/leaderboard_routes.dart';
import '../../features/quizzes/presentation/quizzes_routes.dart';
import '../session/session_cubit.dart';
import 'routes.dart';

export 'routes.dart';

/// Garde d'authentification.
String? redirectFor(SessionState session, String location) {
  switch (session) {
    case SessionUnknown():
      return null;

    case SessionUnauthenticated():
      return location == AppRoutes.login ? null : AppRoutes.login;

    case SessionAuthenticated():
      return location == AppRoutes.login ? AppRoutes.home : null;
  }
}

GoRouter createRouter(SessionCubit session) {
  return GoRouter(
    initialLocation: AppRoutes.login,
    refreshListenable: _CubitListenable(session),
    redirect: (context, state) =>
        redirectFor(session.state, state.matchedLocation),
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (_, __) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (_, __) => const HomePage(),
      ),

      // Routes des autres fonctionnalités.
      ...coursesRoutes,
      ...quizzesRoutes,
      ...attemptsRoutes,
      ...leaderboardRoutes,
    ],
  );
}

/// Adapte le flux du Cubit en Listenable.
class _CubitListenable extends ChangeNotifier {
  _CubitListenable(SessionCubit cubit) {
    _sub = cubit.stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<SessionState> _sub;

  @override
  void dispose() {
    unawaited(_sub.cancel());
    super.dispose();
  }
}
