import 'package:quizarena/core/error/result.dart';
import '../entities/attempt.dart';

abstract interface class AttemptRepository {
  Future<Result<Attempt>> start(String quizId);
  Future<Result<Attempt>> get(String attemptId);
  Future<Result<Attempt>> submit({
    required String attemptId,
    required String questionId,
    required int selectedOptionIndex,
  });
}
