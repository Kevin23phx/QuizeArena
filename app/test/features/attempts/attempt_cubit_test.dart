import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/features/attempts/domain/entities/attempt.dart';
import 'package:quizarena/features/attempts/domain/repositories/attempt_repository.dart';
import 'package:quizarena/features/attempts/presentation/cubit/attempt_cubit.dart';

class MockAttemptRepository extends Mock implements AttemptRepository {}

final now = DateTime.utc(2026, 11, 27);
final activeAttempt = Attempt(
  id: 'attempt-1',
  quizId: 'quiz-1',
  status: AttemptStatus.inProgress,
  score: 0,
  totalPoints: 2,
  currentQuestion: const AttemptQuestion(
    id: 'question-1',
    prompt: 'Question?',
    options: ['A', 'B'],
    points: 2,
    position: 0,
    totalQuestions: 1,
  ),
  timePerQuestionSeconds: 30,
  deadlineAt: now.add(const Duration(seconds: 30)),
  serverTime: now,
);

void main() {
  late MockAttemptRepository repository;
  setUp(() => repository = MockAttemptRepository());

  blocTest<AttemptCubit, AttemptState>(
    'charge la question et démarre le compte à rebours depuis les heures serveur',
    setUp: () => when(
      () => repository.get('attempt-1'),
    ).thenAnswer((_) async => Ok(activeAttempt)),
    build: () => AttemptCubit(repository, 'attempt-1'),
    act: (cubit) => cubit.load(),
    expect: () => [
      const AttemptState(),
      AttemptState(
        attempt: activeAttempt,
        loading: false,
        secondsRemaining: 30,
      ),
    ],
  );

  blocTest<AttemptCubit, AttemptState>(
    'renvoie l’échec de chargement dans l’état',
    setUp: () => when(
      () => repository.get('attempt-1'),
    ).thenAnswer((_) async => const Err(NetworkFailure())),
    build: () => AttemptCubit(repository, 'attempt-1'),
    act: (cubit) => cubit.load(),
    expect: () => [
      const AttemptState(),
      const AttemptState(loading: false, failure: NetworkFailure()),
    ],
  );
}
