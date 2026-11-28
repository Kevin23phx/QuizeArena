import 'package:quizarena/core/error/result.dart';

import '../entities/leaderboard.dart';

abstract interface class LeaderboardRepository {
  /// Lecture ponctuelle (rafraîchissement manuel si le live est indisponible).
  Future<Result<Leaderboard>> fetch(String quizId);

  /// Flux « live » : émet le classement dès le premier appel puis à chaque
  /// mise à jour. Une erreur est émise comme `Err` sans fermer le flux : le
  /// live peut se rétablir seul. Annuler l'abonnement arrête les mises à jour.
  Stream<Result<Leaderboard>> watch(String quizId);
}
