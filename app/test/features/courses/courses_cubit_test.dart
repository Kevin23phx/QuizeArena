import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';
import 'package:quizarena/features/courses/domain/entities/course.dart';
import 'package:quizarena/features/courses/domain/repositories/course_repository.dart';
import 'package:quizarena/features/courses/presentation/cubit/courses_cubit.dart';

class MockCourseRepository extends Mock implements CourseRepository {}

final course = Course(
  id: 'course-1',
  name: 'Mobile',
  description: '',
  teacherId: 'teacher-1',
  createdAt: DateTime.utc(2026),
);

void main() {
  late MockCourseRepository repository;
  setUp(() => repository = MockCourseRepository());

  blocTest<CoursesCubit, CoursesState>(
    'charge les cours',
    setUp: () =>
        when(() => repository.listCourses(page: 1, limit: 50)).thenAnswer(
      (_) async => Ok(Paginated(items: [course], page: 1, limit: 50, total: 1)),
    ),
    build: () => CoursesCubit(repository),
    act: (cubit) => cubit.load(),
    expect: () => [
      const CoursesState(),
      CoursesState(status: CoursesStatus.content, courses: [course]),
    ],
  );

  blocTest<CoursesCubit, CoursesState>(
    'crée un cours avec affichage optimiste puis remplace la ligne temporaire',
    setUp: () => when(
      () => repository.createCourse(name: 'Mobile', description: ''),
    ).thenAnswer((_) async => Ok(course)),
    build: () => CoursesCubit(repository),
    act: (cubit) => cubit.create(name: 'Mobile', description: ''),
    expect: () => [
      isA<CoursesState>().having(
        (s) => s.courses.first.name,
        'nom optimiste',
        'Mobile',
      ),
      CoursesState(status: CoursesStatus.content, courses: [course]),
    ],
  );

  blocTest<CoursesCubit, CoursesState>(
    'annule la création optimiste en cas d’erreur',
    setUp: () => when(
      () => repository.createCourse(name: 'Mobile', description: ''),
    ).thenAnswer((_) async => const Err(NetworkFailure())),
    build: () => CoursesCubit(repository),
    act: (cubit) => cubit.create(name: 'Mobile', description: ''),
    expect: () => [
      isA<CoursesState>().having(
        (s) => s.courses.length,
        'cours temporaire',
        1,
      ),
      const CoursesState(),
    ],
  );
}
