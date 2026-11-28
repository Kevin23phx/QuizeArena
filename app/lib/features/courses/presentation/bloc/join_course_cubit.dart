import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';

import '../../domain/repositories/course_repository.dart';

enum JoinStatus { idle, submitting, success, failure }

class JoinCourseState extends Equatable {
  const JoinCourseState({
    this.status = JoinStatus.idle,
    this.joinedCourseId,
    this.failure,
  });

  final JoinStatus status;
  final String? joinedCourseId;
  final Failure? failure;

  /// Message à afficher sous le champ code (422 par champ, sinon message général).
  String? get codeError {
    final f = failure;
    if (f == null) return null;
    if (f is ValidationFailure) return f.fieldErrors['joinCode'] ?? f.message;
    if (f is NotFoundFailure) return 'Aucun cours ne correspond à ce code.';
    return f.message;
  }

  @override
  List<Object?> get props => [status, joinedCourseId, failure];
}

/// Rejoindre un cours par code. Le contrat rend l'opération idempotente
/// (200 si déjà membre) : il n'y a donc pas de cas 409 à gérer.
class JoinCourseCubit extends Cubit<JoinCourseState> {
  JoinCourseCubit(this._repository) : super(const JoinCourseState());

  final CourseRepository _repository;

  Future<void> submit(String rawCode) async {
    if (state.status == JoinStatus.submitting) return;
    final code = rawCode.trim();
    if (code.isEmpty) {
      emit(const JoinCourseState(
        status: JoinStatus.failure,
        failure: ValidationFailure(
          fieldErrors: {'joinCode': 'Saisissez le code du cours.'},
        ),
      ),);
      return;
    }
    emit(const JoinCourseState(status: JoinStatus.submitting));
    final result = await _repository.joinCourse(code);
    switch (result) {
      case Ok(:final value):
        emit(JoinCourseState(
          status: JoinStatus.success,
          joinedCourseId: value.courseId,
        ),);
      case Err(:final failure):
        emit(JoinCourseState(status: JoinStatus.failure, failure: failure));
    }
  }
}
