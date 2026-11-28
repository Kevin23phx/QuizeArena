/// Chemins des écrans de la feature quizzes (utilisés par les pages et le router).
/// Destination d'un quiz choisi dans le sélecteur.
enum PickTarget { results, leaderboard }

abstract final class QuizPaths {
  static String list(String courseId) => '/courses/$courseId/quizzes';
  static String create(String courseId) => '/courses/$courseId/quizzes/new';
  static String detail(String quizId) => '/quizzes/$quizId';
  static String edit(String quizId) => '/quizzes/$quizId/edit';
  static String attempt(String quizId) => '/quizzes/$quizId/attempt';
  static String result(String quizId) => '/quizzes/$quizId/result';
  static String results(String quizId) => '/quizzes/$quizId/results';
  static String leaderboard(String quizId) => '/quizzes/$quizId/leaderboard';

  /// Choix d'un quiz depuis les onglets Résultats / Classement de l'accueil.
  static String pick(String courseId, PickTarget target) =>
      '/courses/$courseId/quizzes/pick/${target.name}';

  // Patrons go_router
  static const listPattern = '/courses/:courseId/quizzes';
  static const createPattern = '/courses/:courseId/quizzes/new';
  static const detailPattern = '/quizzes/:quizId';
  static const editPattern = '/quizzes/:quizId/edit';
  static const attemptPattern = '/quizzes/:quizId/attempt';
  static const resultPattern = '/quizzes/:quizId/result';
  static const resultsPattern = '/quizzes/:quizId/results';
  static const leaderboardPattern = '/quizzes/:quizId/leaderboard';
  static const pickPattern = '/courses/:courseId/quizzes/pick/:target';
}
