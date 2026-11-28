import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/request_guard.dart';

import '../domain/entities/attempt.dart';
import '../domain/repositories/attempt_repository.dart';
import 'attempt_remote_datasource.dart';
import 'attempts_json.dart';

class AttemptRepositoryImpl implements AttemptRepository {
  AttemptRepositoryImpl(this._remote);

  final AttemptRemoteDataSource _remote;

  @override
  Future<Result<ActiveAttempt>> startAttempt(String quizId) => guardRequest(
        () async => activeAttemptFromJson(await _remote.start(quizId)),
      );

  @override
  Future<Result<void>> saveAnswer({
    required String attemptId,
    required String questionId,
    required int choiceIndex,
  }) =>
      guardRequest(
        () => _remote.saveAnswer(attemptId, questionId, choiceIndex),
      );

  @override
  Future<Result<AttemptResult>> submitAttempt({
    required String attemptId,
    required Map<String, int> answers,
  }) =>
      guardRequest(
        () async =>
            attemptResultFromJson(await _remote.submit(attemptId, answers)),
      );

  @override
  Future<Result<AttemptResult>> getMyResult(String quizId) => guardRequest(
        () async => attemptResultFromJson(await _remote.myResult(quizId)),
      );
}
