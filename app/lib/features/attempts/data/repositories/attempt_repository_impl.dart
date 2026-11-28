import 'package:dio/dio.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/failure_mapper.dart';
import '../../domain/entities/attempt.dart';
import '../../domain/repositories/attempt_repository.dart';
import '../datasources/attempt_remote_datasource.dart';
import '../models/attempt_json.dart';

class AttemptRepositoryImpl implements AttemptRepository {
  AttemptRepositoryImpl(this._remote);
  final AttemptRemoteDataSource _remote;

  @override
  Future<Result<Attempt>> start(String quizId) =>
      _guard(() async => attemptFromJson(await _remote.start(quizId)));
  @override
  Future<Result<Attempt>> get(String attemptId) =>
      _guard(() async => attemptFromJson(await _remote.get(attemptId)));
  @override
  Future<Result<Attempt>> submit({
    required String attemptId,
    required String questionId,
    required int selectedOptionIndex,
  }) =>
      _guard(
        () async => attemptFromJson(
          await _remote.submit(
            attemptId: attemptId,
            questionId: questionId,
            selectedOptionIndex: selectedOptionIndex,
          ),
        ),
      );

  Future<Result<Attempt>> _guard(Future<Attempt> Function() action) async {
    try {
      return Ok(await action());
    } on DioException catch (error) {
      return Err(mapDioException(error));
    }
  }
}
