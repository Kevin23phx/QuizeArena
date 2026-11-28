import 'package:quizarena/core/error/result.dart';

import '../entities/attempt.dart';

/// Passation côté étudiant. Le serveur est l'autorité sur l'heure, la durée,
/// l'unicité de la tentative et la note.
abstract interface class AttemptRepository {
  /// Démarre la tentative, ou REPREND celle en cours (idempotent).
  /// Échecs métier : 403 (quiz fermé / non disponible), 404, 409 (déjà soumise).
  Future<Result<ActiveAttempt>> startAttempt(String quizId);

  /// Enregistre une réponse au fil de l'eau (reprise après coupure réseau).
  Future<Result<void>> saveAnswer({
    required String attemptId,
    required String questionId,
    required int choiceIndex,
  });

  /// Soumet et obtient la note calculée par le serveur. Idempotent : renvoyer
  /// la même soumission donne le même résultat, jamais une seconde correction.
  Future<Result<AttemptResult>> submitAttempt({
    required String attemptId,
    required Map<String, int> answers,
  });

  /// Résultat personnel (404 tant qu'aucune tentative n'est soumise).
  Future<Result<AttemptResult>> getMyResult(String quizId);
}
