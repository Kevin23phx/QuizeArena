import 'package:flutter_test/flutter_test.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/features/attempts/data/demo/demo_attempts_store.dart';
import 'package:quizarena/features/attempts/data/demo/in_memory_attempt_repository.dart';
import 'package:quizarena/features/attempts/presentation/bloc/attempt_cubit.dart';
import 'package:quizarena/features/quizzes/data/repositories/in_memory_quiz_repository.dart';

void main() {
  const quizId = 'quiz-c1-1'; // quiz publié de démo : 2 questions de 2 points
  late DateTime clock;
  late DemoAttemptsStore store;
  late InMemoryAttemptRepository repo;

  AttemptCubit newCubit() =>
      AttemptCubit(repo, quizId, now: () => clock, autoTick: false);

  setUp(() async {
    clock = DateTime.now();
    final quizzes = InMemoryQuizRepository();
    await quizzes.listQuizzes(courseId: 'c1', page: 1, limit: 20);
    store = DemoAttemptsStore(quizzes, now: () => clock);
    repo = InMemoryAttemptRepository(store);
  });

  test('démarrage : questions chargées, minuteur calé sur le serveur',
      () async {
    final cubit = newCubit();
    await cubit.start();
    expect(cubit.state.phase, AttemptPhase.answering);
    expect(cubit.state.total, 2);
    expect(cubit.state.remaining, const Duration(minutes: 20));
    await cubit.close();
  });

  test('le minuteur ignore l\'horloge du téléphone (décalage corrigé)',
      () async {
    final cubit = newCubit();
    await cubit.start();
    // Le téléphone avance de 5 min : le serveur (store) n'a pas bougé, mais le
    // temps restant est calculé avec le décalage mesuré au démarrage.
    clock = clock.add(const Duration(minutes: 5));
    cubit.onTick();
    expect(cubit.state.remaining, const Duration(minutes: 15));
    await cubit.close();
  });

  test('réponses, navigation, soumission : note du serveur', () async {
    final cubit = newCubit();
    await cubit.start();
    cubit.select(0); // bonne réponse Q1
    cubit.next();
    expect(cubit.state.isLast, isTrue);
    cubit.select(1); // bonne réponse Q2
    await cubit.submit();
    expect(cubit.state.phase, AttemptPhase.done);
    expect(cubit.state.result!.score, 4);
    expect(cubit.state.result!.maxScore, 4);
    expect(cubit.state.result!.rank, 1);
    await cubit.close();
  });

  test('question sans réponse : 0 point et libellé « Aucune réponse »',
      () async {
    final cubit = newCubit();
    await cubit.start();
    cubit.select(0);
    await cubit.submit();
    final details = cubit.state.result!.details;
    expect(details[0].pointsEarned, 2);
    expect(details[1].pointsEarned, 0);
    expect(details[1].selectedLabel, 'Aucune réponse');
    await cubit.close();
  });

  test('soumission idempotente : même résultat, pas de seconde correction',
      () async {
    final cubit = newCubit();
    await cubit.start();
    cubit.select(0);
    await cubit.submit();
    final first = cubit.state.result!;
    final again = await repo.submitAttempt(
      attemptId: first.attemptId,
      answers: const {},
    );
    expect(again.toString(), isNotEmpty);
    expect((again as dynamic).value.score, first.score);
    await cubit.close();
  });

  test('expiration : soumission automatique, réponses tardives non comptées',
      () async {
    final cubit = newCubit();
    await cubit.start();
    cubit.select(0); // enregistrée avant l'expiration
    await Future<void>.delayed(Duration.zero);
    clock = clock.add(const Duration(minutes: 21));
    cubit.onTick();
    expect(cubit.state.remaining, Duration.zero);
    await cubit.stream.firstWhere((s) => s.phase == AttemptPhase.done);
    expect(cubit.state.result!.expired, isTrue);
    expect(cubit.state.result!.score, 2);
    await cubit.close();
  });

  test('reprise : les réponses déjà enregistrées reviennent', () async {
    final first = newCubit();
    await first.start();
    first.select(2);
    await Future<void>.delayed(Duration.zero);
    await first.close();

    final second = newCubit();
    await second.start();
    expect(second.state.answers.length, 1);
    expect(second.state.answers.values.single, 2);
    await second.close();
  });

  test('tentative déjà soumise : 409 et accès au résultat', () async {
    final done = newCubit();
    await done.start();
    await done.submit();
    await done.close();

    final again = newCubit();
    await again.start();
    expect(again.state.phase, AttemptPhase.error);
    expect(again.state.failure, isA<ConflictFailure>());
    expect(again.state.alreadySubmitted, isTrue);
    await again.close();
  });

  test('quiz introuvable : erreur 404, pas de crash', () async {
    final cubit =
        AttemptCubit(repo, 'inconnu', now: () => clock, autoTick: false);
    await cubit.start();
    expect(cubit.state.failure, isA<NotFoundFailure>());
    await cubit.close();
  });
}
