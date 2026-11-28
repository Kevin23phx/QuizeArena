import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizarena/core/widgets/state_view.dart';
import 'package:quizarena/features/attempts/data/demo/demo_attempts_store.dart';
import 'package:quizarena/features/attempts/data/demo/in_memory_attempt_repository.dart';
import 'package:quizarena/features/attempts/presentation/bloc/teacher_results_bloc.dart';
import 'package:quizarena/features/quizzes/data/repositories/in_memory_quiz_repository.dart';
import 'package:quizarena/features/attempts/domain/entities/quiz_results.dart';

void main() {
  const quizId = 'quiz-c1-1';
  late InMemoryQuizResultsRepository repo;
  late DemoAttemptsStore store;

  setUp(() async {
    final quizzes = InMemoryQuizRepository();
    await quizzes.listQuizzes(courseId: 'c1', page: 1, limit: 20);
    store = DemoAttemptsStore(quizzes);
    repo = InMemoryQuizResultsRepository(store);
  });

  blocTest<TeacherResultsBloc, TeacherResultsState>(
    'charge la synthèse et la liste des étudiants',
    build: () => TeacherResultsBloc(repo, quizId: quizId),
    act: (b) => b.add(const TeacherResultsStarted()),
    wait: const Duration(seconds: 2),
    verify: (b) {
      expect(b.state.status, ViewStatus.content);
      expect(b.state.summary!.attemptCount, 6);
      expect(b.state.students.length, 6);
    },
  );

  blocTest<TeacherResultsBloc, TeacherResultsState>(
    'filtre par étudiant : la synthèse reste affichée',
    build: () => TeacherResultsBloc(repo, quizId: quizId),
    act: (b) async {
      b.add(const TeacherResultsStarted());
      await Future<void>.delayed(const Duration(seconds: 1));
      b.add(const TeacherResultsFilterChanged('aminata'));
    },
    wait: const Duration(seconds: 2),
    verify: (b) {
      expect(b.state.students.map((s) => s.studentName), ['Aminata S.']);
      expect(b.state.summary, isNotNull);
    },
  );

  blocTest<TeacherResultsBloc, TeacherResultsState>(
    'filtre sans résultat : état vide',
    build: () => TeacherResultsBloc(repo, quizId: quizId),
    act: (b) => b.add(const TeacherResultsFilterChanged('zzz')),
    wait: const Duration(seconds: 2),
    verify: (b) => expect(b.state.status, ViewStatus.empty),
  );

  blocTest<TeacherResultsBloc, TeacherResultsState>(
    'quiz inconnu : erreur avec reprise possible',
    build: () => TeacherResultsBloc(repo, quizId: 'inconnu'),
    act: (b) => b.add(const TeacherResultsStarted()),
    wait: const Duration(seconds: 1),
    verify: (b) {
      expect(b.state.status, ViewStatus.error);
      expect(b.state.failure, isNotNull);
    },
  );

  test('classement « compétition » : égalité = même rang, suivant sauté',
      () async {
    final board = await store.board(quizId);
    final rows = (board as dynamic).value.rows as List<DemoRow>;
    for (final r in rows) {
      final better = rows.where((o) => o.score > r.score).length;
      expect(r.rank, better + 1);
    }
    for (var i = 1; i < rows.length; i++) {
      expect(rows[i - 1].score >= rows[i].score, isTrue);
    }
  });

  test('par question : taux de réussite cohérent', () async {
    final result = await repo.listQuestionStats(quizId);
    final stats = (result as dynamic).value as List<QuestionStat>;
    expect(stats.length, 2);
    for (final s in stats) {
      expect(s.correctCount <= s.answeredCount, isTrue);
      expect(s.correctRate >= 0 && s.correctRate <= 1, isTrue);
    }
  });
}
