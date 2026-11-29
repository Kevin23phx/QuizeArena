import '../../domain/entities/attempt.dart';

Attempt attemptFromJson(Map<String, dynamic> json) {
  final current = json['currentQuestion'] as Map<String, dynamic>?;
  final rawAnswers = json['answers'] as List<dynamic>? ?? const [];
  return Attempt(
    id: json['id'] as String,
    quizId: json['quizId'] as String,
    status: json['status'] == 'completed'
        ? AttemptStatus.completed
        : AttemptStatus.inProgress,
    score: json['score'] as int,
    totalPoints: json['totalPoints'] as int,
    currentQuestion: current == null
        ? null
        : AttemptQuestion(
            id: current['id'] as String,
            prompt: current['prompt'] as String,
            options: (current['options'] as List<dynamic>).cast<String>(),
            points: current['points'] as int,
            position: current['position'] as int,
            totalQuestions: current['totalQuestions'] as int,
          ),
    timePerQuestionSeconds: json['timePerQuestionSeconds'] as int?,
    deadlineAt: json['deadlineAt'] == null
        ? null
        : DateTime.parse(json['deadlineAt'] as String),
    serverTime: json['serverTime'] == null
        ? null
        : DateTime.parse(json['serverTime'] as String),
    answers: rawAnswers.map((raw) {
      final answer = raw as Map<String, dynamic>;
      return AttemptAnswer(
        questionId: answer['questionId'] as String,
        prompt: answer['prompt'] as String,
        options: (answer['options'] as List<dynamic>).cast<String>(),
        correctOptionIndex: answer['correctOptionIndex'] as int,
        selectedOptionIndex: answer['selectedOptionIndex'] as int?,
        isCorrect: answer['isCorrect'] as bool,
        pointsEarned: answer['pointsEarned'] as int,
      );
    }).toList(),
  );
}
