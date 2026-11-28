import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/widgets/state_view.dart';

import '../../domain/entities/course.dart';
import '../../domain/repositories/course_repository.dart';

class CourseDetailState extends Equatable {
  const CourseDetailState({
    this.status = ViewStatus.loading,
    this.course,
    this.failure,
  });

  final ViewStatus status;
  final Course? course;
  final Failure? failure;

  @override
  List<Object?> get props => [status, course, failure];
}

class CourseDetailCubit extends Cubit<CourseDetailState> {
  CourseDetailCubit(this._repository, this.courseId)
      : super(const CourseDetailState());

  final CourseRepository _repository;
  final String courseId;

  Future<void> load() async {
    emit(const CourseDetailState());
    final result = await _repository.getCourse(courseId);
    switch (result) {
      case Ok(:final value):
        emit(CourseDetailState(status: ViewStatus.content, course: value));
      case Err(:final failure):
        emit(CourseDetailState(status: ViewStatus.error, failure: failure));
    }
  }
}
