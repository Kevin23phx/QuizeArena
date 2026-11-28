import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/widgets/state_view.dart';
import 'package:quizarena/features/quizzes/data/repositories/in_memory_quiz_repository.dart';
import 'package:quizarena/features/quizzes/presentation/bloc/quizzes_bloc.dart';

/// Repository dont la suppression peut échouer, pour tester le rollback.
class _FlakyRepo extends InMemoryQuizRepository {
  bool failDelete = false;

  @override
  Future<Result<void>> deleteQuiz(String quizId) async {
    if (failDelete) return const Err(NetworkFailure());
    return super.deleteQuiz(quizId);
  }
}

void main() {
  late _FlakyRepo repo;

  setUp(() => repo = _FlakyRepo());

  Future<QuizzesBloc> loaded() async {
    final bloc = QuizzesBloc(repo, courseId: 'c1')..add(const QuizzesStarted());
    await bloc.stream.firstWhere((s) => s.status == ViewStatus.content);
    return bloc;
  }

  test('suppression OPTIMISTE : le quiz disparaît avant la réponse du serveur',
      () async {
    final bloc = await loaded();
    final before = bloc.state.quizzes.length;
    final id = bloc.state.quizzes.first.id;

    bloc.add(QuizDeleteRequested(id));
    // Premier état émis : déjà retiré, alors que le serveur n'a pas répondu.
    final optimistic = await bloc.stream.first;
    expect(optimistic.quizzes.length, before - 1);
    expect(optimistic.quizzes.any((q) => q.id == id), isFalse);
    await bloc.close();
  });

  test('succès serveur : le quiz reste supprimé, aucune erreur signalée',
      () async {
    final bloc = await loaded();
    final id = bloc.state.quizzes.first.id;
    bloc.add(QuizDeleteRequested(id));
    await Future<void>.delayed(const Duration(seconds: 1));
    expect(bloc.state.quizzes.any((q) => q.id == id), isFalse);
    expect(bloc.state.actionFailure, isNull);
    await bloc.close();
  });

  test('ROLLBACK : échec serveur, le quiz revient à sa place avec une erreur',
      () async {
    final bloc = await loaded();
    final original = [...bloc.state.quizzes];
    repo.failDelete = true;

    bloc.add(QuizDeleteRequested(original[1].id));
    await bloc.stream.firstWhere((s) => s.actionId == 1);

    expect(bloc.state.quizzes, original); // même contenu, même ordre
    expect(bloc.state.actionFailure, isA<NetworkFailure>());
    expect(bloc.state.status, ViewStatus.content);
    await bloc.close();
  });

  test('supprimer le dernier quiz puis rollback : on repasse de vide à contenu',
      () async {
    final bloc = await loaded();
    repo.failDelete = true;
    for (final q in [...bloc.state.quizzes]) {
      bloc.add(QuizDeleteRequested(q.id));
    }
    await Future<void>.delayed(const Duration(seconds: 1));
    expect(bloc.state.quizzes.length, 2);
    expect(bloc.state.status, ViewStatus.content);
    await bloc.close();
  });

  blocTest<QuizzesBloc, QuizzesState>(
    'quiz inconnu : aucun effet',
    build: () => QuizzesBloc(repo, courseId: 'c1'),
    act: (b) => b.add(const QuizDeleteRequested('inexistant')),
    expect: () => <QuizzesState>[],
  );
}
