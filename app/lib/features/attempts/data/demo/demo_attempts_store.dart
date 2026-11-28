import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/features/quizzes/domain/entities/question.dart';
import 'package:quizarena/features/quizzes/domain/entities/quiz.dart';
import 'package:quizarena/features/quizzes/domain/repositories/quiz_repository.dart';

import '../../domain/entities/attempt.dart';
import '../../domain/entities/quiz_results.dart';

/// ÉTAT DE DÉMONSTRATION partagé par les repositories attempts, résultats et
/// classement (USE_FAKE_DATA=true). Il joue le rôle du SERVEUR : il corrige,
/// classe et ne divulgue la bonne réponse qu'après soumission.
/// Couplage volontaire et limité à la démo ; le vrai code passe par l'API.
class DemoAttemptsStore {
  DemoAttemptsStore(this._quizzes, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final QuizRepository _quizzes;
  final DateTime Function() _now;

  static const meId = 'me';
  static const _names = [
    'Aminata S.',
    'Issouf K.',
    'Fatou O.',
    'Moussa T.',
    'Salif D.',
    'Awa B.',
  ];
  static const _extraNames = ['Nadia R.', 'Ibrahim Z.', 'Mariam C.'];

  final Map<String, _QuizState> _states = {};

  Future<void> _latency() =>
      Future<void>.delayed(const Duration(milliseconds: 300));

  Future<_QuizState?> _stateOf(String quizId) async {
    final cached = _states[quizId];
    if (cached != null) return cached;
    final quizResult = await _quizzes.getQuiz(quizId);
    final questionsResult = await _quizzes.listQuestions(quizId);
    if (quizResult is! Ok<Quiz> || questionsResult is! Ok<List<Question>>) {
      return null;
    }
    final state = _QuizState(
      quiz: quizResult.value,
      questions: questionsResult.value,
    );
    for (var i = 0; i < _names.length; i++) {
      state.students.add(_seedStudent(i, _names[i], state.questions));
    }
    _states[quizId] = state;
    return state;
  }

  /// Réponses déterministes mais variées, pour des scores différents.
  _Student _seedStudent(int i, String name, List<Question> questions) {
    final answers = <String, int>{};
    for (var j = 0; j < questions.length; j++) {
      final q = questions[j];
      final correct = i.isEven ? (i + 2 * j) % 4 != 0 : (i + j) % 3 != 0;
      answers[q.id] =
          correct ? q.correctIndex : (q.correctIndex + 1) % q.choices.length;
    }
    return _Student('student-$i', name, answers);
  }

  int _scoreOf(Map<String, int> answers, List<Question> questions) {
    var total = 0;
    for (final q in questions) {
      if (answers[q.id] == q.correctIndex) total += q.points;
    }
    return total;
  }

  int _maxOf(List<Question> questions) =>
      questions.fold<int>(0, (sum, q) => sum + q.points);

  // --- passation ---

  Future<Result<ActiveAttempt>> start(String quizId) async {
    await _latency();
    final state = await _stateOf(quizId);
    if (state == null) return const Err(NotFoundFailure('Quiz introuvable.'));
    final now = _now();
    if (!state.quiz.isOpenAt(now) || state.questions.isEmpty) {
      return const Err(ForbiddenFailure('Ce quiz n\'est pas disponible.'));
    }
    final me = state.me;
    if (me != null && me.submitted) {
      return const Err(ConflictFailure('Vous avez déjà passé ce quiz.'));
    }
    final current = state.me ??= _Me(
      startedAt: now,
      expiresAt: now.add(Duration(minutes: state.quiz.durationMinutes)),
    );
    return Ok(ActiveAttempt(
      id: 'attempt-$quizId',
      quizId: quizId,
      quizTitle: state.quiz.title,
      startedAt: current.startedAt,
      expiresAt: current.expiresAt,
      serverNow: now,
      questions: [
        for (final q in state.questions)
          AttemptQuestion(
            id: q.id,
            text: q.text,
            choices: q.choices,
            points: q.points,
          ),
      ],
      savedAnswers: Map<String, int>.of(current.answers),
    ),);
  }

  Future<Result<void>> saveAnswer(
    String attemptId,
    String questionId,
    int choiceIndex,
  ) async {
    final quizId = attemptId.replaceFirst('attempt-', '');
    final me = _states[quizId]?.me;
    if (me == null || me.submitted) {
      return const Err(ConflictFailure('Tentative déjà soumise.'));
    }
    me.answers[questionId] = choiceIndex;
    return const Ok<void>(null);
  }

  Future<Result<AttemptResult>> submit(
    String attemptId,
    Map<String, int> answers,
  ) async {
    await _latency();
    final quizId = attemptId.replaceFirst('attempt-', '');
    final state = _states[quizId];
    final me = state?.me;
    if (state == null || me == null) {
      return const Err(NotFoundFailure('Tentative introuvable.'));
    }
    // Idempotent : une seconde soumission renvoie le même résultat.
    if (me.submitted) return Ok(_resultOf(state));

    final now = _now();
    // Après expiration (+ marge), seules les réponses déjà enregistrées comptent.
    final late = now.isAfter(me.expiresAt.add(const Duration(seconds: 5)));
    if (late) {
      me.expired = true;
    } else {
      me.answers.addAll(answers);
    }
    me.submitted = true;
    me.submittedAt = now.isAfter(me.expiresAt) ? me.expiresAt : now;
    return Ok(_resultOf(state));
  }

  Future<Result<AttemptResult>> myResult(String quizId) async {
    await _latency();
    final state = await _stateOf(quizId);
    final me = state?.me;
    if (state == null || me == null || !me.submitted) {
      return const Err(NotFoundFailure('Aucun résultat pour ce quiz.'));
    }
    return Ok(_resultOf(state));
  }

  AttemptResult _resultOf(_QuizState state) {
    final me = state.me!;
    final board = _ranked(state);
    final rank = board.indexWhere((e) => e.id == meId);
    final details = [
      for (final q in state.questions)
        QuestionResult(
          questionId: q.id,
          text: q.text,
          choices: q.choices,
          correctIndex: q.correctIndex,
          selectedIndex: me.answers[q.id],
          points: q.points,
          pointsEarned: me.answers[q.id] == q.correctIndex ? q.points : 0,
        ),
    ];
    return AttemptResult(
      attemptId: 'attempt-${state.quiz.id}',
      quizId: state.quiz.id,
      quizTitle: state.quiz.title,
      score: _scoreOf(me.answers, state.questions),
      maxScore: _maxOf(state.questions),
      durationSeconds: me.submittedAt!.difference(me.startedAt).inSeconds,
      expired: me.expired,
      rank: rank < 0 ? null : board[rank].rank,
      participants: board.length,
      details: details,
    );
  }

  // --- vue enseignant ---

  Future<Result<QuizResultsSummary>> summary(String quizId) async {
    await _latency();
    final state = await _stateOf(quizId);
    if (state == null) return const Err(NotFoundFailure('Quiz introuvable.'));
    final board = _ranked(state);
    final total = board.fold<int>(0, (s, e) => s + e.score);
    return Ok(QuizResultsSummary(
      quizTitle: state.quiz.title,
      attemptCount: board.length,
      averageScore: board.isEmpty ? 0 : total / board.length,
      maxScore: _maxOf(state.questions),
    ),);
  }

  Future<Result<List<StudentScore>>> students(String quizId) async {
    await _latency();
    final state = await _stateOf(quizId);
    if (state == null) return const Err(NotFoundFailure('Quiz introuvable.'));
    final max = _maxOf(state.questions);
    return Ok([
      for (final e in _ranked(state))
        StudentScore(
          studentId: e.id,
          studentName: e.name,
          score: e.score,
          maxScore: max,
        ),
    ]);
  }

  Future<Result<List<QuestionStat>>> questionStats(String quizId) async {
    await _latency();
    final state = await _stateOf(quizId);
    if (state == null) return const Err(NotFoundFailure('Quiz introuvable.'));
    final all = _submittedAnswers(state);
    return Ok([
      for (final q in state.questions)
        QuestionStat(
          questionId: q.id,
          text: q.text,
          order: q.order,
          answeredCount: all.where((a) => a.containsKey(q.id)).length,
          correctCount: all.where((a) => a[q.id] == q.correctIndex).length,
        ),
    ]);
  }

  // --- classement ---

  Future<Result<DemoBoard>> board(String quizId) async {
    final state = await _stateOf(quizId);
    if (state == null) return const Err(NotFoundFailure('Quiz introuvable.'));
    return Ok(DemoBoard(
      quizTitle: state.quiz.title,
      maxScore: _maxOf(state.questions),
      rows: _ranked(state),
    ),);
  }

  /// Simule l'arrivée d'une nouvelle soumission (démo du live).
  void simulateSubmission(String quizId) {
    final state = _states[quizId];
    if (state == null || state.extras >= _extraNames.length) return;
    final name = _extraNames[state.extras];
    state.extras++;
    state.students.add(_seedStudent(10 + state.extras, name, state.questions));
  }

  List<Map<String, int>> _submittedAnswers(_QuizState state) => [
        for (final s in state.students) s.answers,
        if (state.me?.submitted ?? false) state.me!.answers,
      ];

  /// Classement : rang « compétition » (égalité = même rang, suivant sauté).
  List<DemoRow> _ranked(_QuizState state) {
    final rows = <DemoRow>[
      for (final s in state.students)
        DemoRow(
          id: s.id,
          name: s.name,
          score: _scoreOf(s.answers, state.questions),
          isMe: false,
        ),
      if (state.me?.submitted ?? false)
        DemoRow(
          id: meId,
          name: 'Moi',
          score: _scoreOf(state.me!.answers, state.questions),
          isMe: true,
        ),
    ]..sort((a, b) => b.score.compareTo(a.score));
    return [
      for (final r in rows)
        r.withRank(1 + rows.where((o) => o.score > r.score).length),
    ];
  }
}

class DemoBoard {
  const DemoBoard({
    required this.quizTitle,
    required this.maxScore,
    required this.rows,
  });

  final String quizTitle;
  final int maxScore;
  final List<DemoRow> rows;
}

class DemoRow {
  const DemoRow({
    required this.id,
    required this.name,
    required this.score,
    required this.isMe,
    this.rank = 0,
  });

  final String id;
  final String name;
  final int score;
  final bool isMe;
  final int rank;

  DemoRow withRank(int rank) =>
      DemoRow(id: id, name: name, score: score, isMe: isMe, rank: rank);
}

class _QuizState {
  _QuizState({required this.quiz, required this.questions});

  final Quiz quiz;
  final List<Question> questions;
  final List<_Student> students = [];
  _Me? me;
  int extras = 0;
}

class _Student {
  _Student(this.id, this.name, this.answers);

  final String id;
  final String name;
  final Map<String, int> answers;
}

class _Me {
  _Me({required this.startedAt, required this.expiresAt});

  final DateTime startedAt;
  final DateTime expiresAt;
  final Map<String, int> answers = {};
  bool submitted = false;
  bool expired = false;
  DateTime? submittedAt;
}
