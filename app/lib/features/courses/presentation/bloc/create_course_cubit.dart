import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';

import '../../domain/entities/course.dart';
import '../../domain/repositories/course_repository.dart';

enum CreateStatus { idle, submitting, success, failure }

class CreateCourseState extends Equatable {
  const CreateCourseState({
    this.status = CreateStatus.idle,
    this.created,
    this.failure,
  });

  final CreateStatus status;
  final Course? created;
  final Failure? failure;

  String? fieldError(String field) {
    final f = failure;
    return f is ValidationFailure ? f.fieldErrors[field] : null;
  }

  @override
  List<Object?> get props => [status, created, failure];
}

class CreateCourseCubit extends Cubit<CreateCourseState> {
  CreateCourseCubit(this._repository) : super(const CreateCourseState());

  final CourseRepository _repository;

  Future<void> submit({required String name, String? description}) async {
    if (state.status == CreateStatus.submitting) return;
    if (name.trim().isEmpty) {
      emit(const CreateCourseState(
        status: CreateStatus.failure,
        failure: ValidationFailure(
          fieldErrors: {'name': 'Le nom du cours est requis.'},
        ),
      ),);
      return;
    }
    emit(const CreateCourseState(status: CreateStatus.submitting));
    final result = await _repository.createCourse(
      name: name.trim(),
      description: description?.trim(),
    );
    switch (result) {
      case Ok(:final value):
        emit(CreateCourseState(status: CreateStatus.success, created: value));
      case Err(:final failure):
        emit(CreateCourseState(status: CreateStatus.failure, failure: failure));
    }
  }
}
