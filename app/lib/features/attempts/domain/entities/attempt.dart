import 'package:equatable/equatable.dart';

/// Question telle que la voit l'ÉTUDIANT pendant une tentative : jamais de
/// bonne réponse (DTO distinct de `quizzes`' Question).
class AttemptQuestion extends Equatable {
  const AttemptQuestion({
    required this.id,
    required this.text,
    required this.choices,
    required this.points,
  });

  final String id;
  final String text;
  final List<String> choices;
  final int points;

  @override
  List<Object?> get props => [id, text, choices, points];
}

/// Tentative en cours. `serverNow` permet de corriger le décalage d'horloge du
/// téléphone : le minuteur affiché est INDICATIF, le serveur décide de la clôture.
class ActiveAttempt extends Equatable {
  const ActiveAttempt({
    required this.id,
    required this.quizId,
    required this.quizTitle,
    required this.startedAt,
    required this.expiresAt,
    required this.serverNow,
    required this.questions,
    this.savedAnswers = const {},
  });

  final String id;
  final String quizId;
  final String quizTitle;
  final DateTime startedAt;
  final DateTime expiresAt;
  final DateTime serverNow;
  final List<AttemptQuestion> questions;

  /// Réponses déjà enregistrées côté serveur (reprise après coupure).
  final Map<String, int> savedAnswers;

  @override
  List<Object?> get props => [
        id,
        quizId,
        quizTitle,
        startedAt,
        expiresAt,
        serverNow,
        questions,
        savedAnswers,
      ];
}

/// Détail d'une question dans le résultat. Les bonnes réponses ne sont
/// fournies par le serveur qu'APRÈS soumission.
class QuestionResult extends Equatable {
  const QuestionResult({
    required this.questionId,
    required this.text,
    required this.choices,
    required this.correctIndex,
    required this.points,
    required this.pointsEarned,
    this.selectedIndex,
  });

  final String questionId;
  final String text;
  final List<String> choices;
  final int correctIndex;
  final int? selectedIndex;
  final int points;
  final int pointsEarned;

  bool get isCorrect => selectedIndex == correctIndex;

  String get selectedLabel => selectedIndex == null ||
          selectedIndex! < 0 ||
          selectedIndex! >= choices.length
      ? 'Aucune réponse'
      : choices[selectedIndex!];

  String get correctLabel => correctIndex >= 0 && correctIndex < choices.length
      ? choices[correctIndex]
      : '';

  @override
  List<Object?> get props => [
        questionId,
        text,
        choices,
        correctIndex,
        selectedIndex,
        points,
        pointsEarned,
      ];
}

class AttemptResult extends Equatable {
  const AttemptResult({
    required this.attemptId,
    required this.quizId,
    required this.quizTitle,
    required this.score,
    required this.maxScore,
    required this.durationSeconds,
    required this.expired,
    required this.details,
    this.rank,
    this.participants,
  });

  final String attemptId;
  final String quizId;
  final String quizTitle;
  final int score;
  final int maxScore;
  final int durationSeconds;

  /// Vrai si la tentative a été clôturée par le serveur à l'expiration.
  final bool expired;
  final int? rank;
  final int? participants;
  final List<QuestionResult> details;

  @override
  List<Object?> get props => [
        attemptId,
        quizId,
        quizTitle,
        score,
        maxScore,
        durationSeconds,
        expired,
        rank,
        participants,
        details,
      ];
}
