import 'package:equatable/equatable.dart';

/// Vue ENSEIGNANT : synthèse d'un quiz.
class QuizResultsSummary extends Equatable {
  const QuizResultsSummary({
    required this.quizTitle,
    required this.attemptCount,
    required this.averageScore,
    required this.maxScore,
  });

  final String quizTitle;
  final int attemptCount;
  final double averageScore;
  final int maxScore;

  @override
  List<Object?> get props => [quizTitle, attemptCount, averageScore, maxScore];
}

/// Une ligne de la liste « Étudiants ».
class StudentScore extends Equatable {
  const StudentScore({
    required this.studentId,
    required this.studentName,
    required this.score,
    required this.maxScore,
  });

  final String studentId;
  final String studentName;
  final int score;
  final int maxScore;

  @override
  List<Object?> get props => [studentId, studentName, score, maxScore];
}

/// Une ligne de l'onglet « Par question ».
class QuestionStat extends Equatable {
  const QuestionStat({
    required this.questionId,
    required this.text,
    required this.order,
    required this.correctCount,
    required this.answeredCount,
  });

  final String questionId;
  final String text;
  final int order;
  final int correctCount;
  final int answeredCount;

  double get correctRate =>
      answeredCount == 0 ? 0 : correctCount / answeredCount;

  @override
  List<Object?> get props =>
      [questionId, text, order, correctCount, answeredCount];
}
