import '../domain/entities/attempt.dart';
import '../domain/entities/quiz_results.dart';

AttemptQuestion attemptQuestionFromJson(Map<String, dynamic> json) {
  return AttemptQuestion(
    id: json['id'] as String,
    text: json['text'] as String,
    choices: [for (final c in json['choices'] as List<dynamic>) c as String],
    points: json['points'] as int,
  );
}

/// { id, quizId, quizTitle, startedAt, expiresAt, serverTime, questions: [...],
///   answers: [ { questionId, choiceIndex } ] }
ActiveAttempt activeAttemptFromJson(Map<String, dynamic> json) {
  final saved = <String, int>{
    for (final a in (json['answers'] as List<dynamic>? ?? const []))
      (a as Map<String, dynamic>)['questionId'] as String:
          a['choiceIndex'] as int,
  };
  return ActiveAttempt(
    id: json['id'] as String,
    quizId: json['quizId'] as String,
    quizTitle: json['quizTitle'] as String? ?? 'Quiz',
    startedAt: DateTime.parse(json['startedAt'] as String),
    expiresAt: DateTime.parse(json['expiresAt'] as String),
    serverNow: DateTime.parse(json['serverTime'] as String),
    questions: [
      for (final q in json['questions'] as List<dynamic>)
        attemptQuestionFromJson(q as Map<String, dynamic>),
    ],
    savedAnswers: saved,
  );
}

QuestionResult questionResultFromJson(Map<String, dynamic> json) {
  return QuestionResult(
    questionId: json['questionId'] as String,
    text: json['text'] as String,
    choices: [for (final c in json['choices'] as List<dynamic>) c as String],
    correctIndex: json['correctIndex'] as int,
    selectedIndex: json['selectedIndex'] as int?,
    points: json['points'] as int,
    pointsEarned: json['pointsEarned'] as int,
  );
}

AttemptResult attemptResultFromJson(Map<String, dynamic> json) {
  return AttemptResult(
    attemptId: json['attemptId'] as String,
    quizId: json['quizId'] as String,
    quizTitle: json['quizTitle'] as String? ?? 'Quiz',
    score: json['score'] as int,
    maxScore: json['maxScore'] as int,
    durationSeconds: json['durationSeconds'] as int,
    expired: json['expired'] as bool? ?? false,
    rank: json['rank'] as int?,
    participants: json['participants'] as int?,
    details: [
      for (final d in json['details'] as List<dynamic>)
        questionResultFromJson(d as Map<String, dynamic>),
    ],
  );
}

QuizResultsSummary summaryFromJson(Map<String, dynamic> json) {
  return QuizResultsSummary(
    quizTitle: json['quizTitle'] as String? ?? 'Quiz',
    attemptCount: json['attemptCount'] as int,
    averageScore: (json['averageScore'] as num).toDouble(),
    maxScore: json['maxScore'] as int,
  );
}

StudentScore studentScoreFromJson(Map<String, dynamic> json) {
  return StudentScore(
    studentId: json['studentId'] as String,
    studentName: json['studentName'] as String,
    score: json['score'] as int,
    maxScore: json['maxScore'] as int,
  );
}

QuestionStat questionStatFromJson(Map<String, dynamic> json) {
  return QuestionStat(
    questionId: json['questionId'] as String,
    text: json['text'] as String,
    order: json['order'] as int,
    correctCount: json['correctCount'] as int,
    answeredCount: json['answeredCount'] as int,
  );
}

/// Corps de POST /attempts/{id}/submit.
Map<String, dynamic> submitBody(Map<String, int> answers) => {
      'answers': [
        for (final e in answers.entries)
          {'questionId': e.key, 'choiceIndex': e.value},
      ],
    };
