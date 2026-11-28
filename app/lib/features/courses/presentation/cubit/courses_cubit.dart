import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';
import '../../domain/entities/course.dart';
import '../../domain/repositories/course_repository.dart';

enum CoursesStatus { loading, empty, error, content }

class CoursesState extends Equatable {
  const CoursesState({
    this.status = CoursesStatus.loading,
    this.courses = const [],
    this.failure,
  });
  final CoursesStatus status;
  final List<Course> courses;
  final Failure? failure;

  @override
  List<Object?> get props => [status, courses, failure];
}

class CoursesCubit extends Cubit<CoursesState> {
  CoursesCubit(this._repository) : super(const CoursesState());
  final CourseRepository _repository;

  Future<void> load() async {
    emit(const CoursesState());
    final result = await _repository.listCourses(page: 1, limit: 50);
    switch (result) {
      case Ok<Paginated<Course>>(:final value):
        emit(
          CoursesState(
            status: value.items.isEmpty
                ? CoursesStatus.empty
                : CoursesStatus.content,
            courses: value.items,
          ),
        );
      case Err<Paginated<Course>>(:final failure):
        emit(CoursesState(status: CoursesStatus.error, failure: failure));
    }
  }

  Future<Failure?> join(String code) async {
    final result = await _repository.joinCourse(code.trim().toUpperCase());
    switch (result) {
      case Ok<void>():
        await load();
        return null;
      case Err<void>(:final failure):
        return failure;
    }
  }

  Future<Failure?> create({
    required String name,
    required String description,
  }) async {
    final previousState = state;
    final optimisticCourse = Course(
      id: 'pending-${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      description: description.trim(),
      teacherId: '',
      createdAt: DateTime.now(),
    );
    emit(
      CoursesState(
        status: CoursesStatus.content,
        courses: [optimisticCourse, ...previousState.courses],
      ),
    );
    final result = await _repository.createCourse(
      name: name.trim(),
      description: description.trim(),
    );
    switch (result) {
      case Ok<Course>(:final value):
        emit(
          CoursesState(
            status: CoursesStatus.content,
            courses: [
              value,
              ...state.courses.where(
                (course) => course.id != optimisticCourse.id,
              ),
            ],
          ),
        );
        return null;
      case Err<Course>(:final failure):
        emit(previousState);
        return failure;
    }
  }

  Future<Failure?> update({
    required Course course,
    required String name,
    required String description,
  }) async {
    final previousState = state;
    emit(
      CoursesState(
        status: CoursesStatus.content,
        courses: state.courses.map(
          (item) {
            if (item.id == course.id) {
              return item.copyWith(
                name: name.trim(),
                description: description.trim(),
              );
            }
            return item;
          },
        ).toList(),
      ),
    );
    final result = await _repository.updateCourse(
      courseId: course.id,
      name: name.trim(),
      description: description.trim(),
    );
    switch (result) {
      case Ok<Course>(:final value):
        emit(
          CoursesState(
            status: CoursesStatus.content,
            courses: state.courses
                .map((item) => item.id == value.id ? value : item)
                .toList(),
          ),
        );
        return null;
      case Err<Course>(:final failure):
        emit(previousState);
        return failure;
    }
  }
}
