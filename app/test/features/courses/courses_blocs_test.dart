import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/storage/token_storage.dart';
import 'package:quizarena/core/widgets/state_view.dart';
import 'package:quizarena/features/courses/data/repositories/in_memory_course_repository.dart';
import 'package:quizarena/features/courses/presentation/bloc/courses_bloc.dart';
import 'package:quizarena/features/courses/presentation/bloc/create_course_cubit.dart';
import 'package:quizarena/features/courses/presentation/bloc/join_course_cubit.dart';

void main() {
  InMemoryCourseRepository repo(UserRole role) =>
      InMemoryCourseRepository(() => role);

  group('InMemoryCourseRepository (règles du contrat)', () {
    test('l\'enseignant voit le joinCode, l\'étudiant non', () async {
      final t = await repo(UserRole.teacher).listCourses(page: 1, limit: 20);
      final s = await repo(UserRole.student).listCourses(page: 1, limit: 20);
      expect(t.toString(), isNotEmpty);
      final teacherItems = (t as dynamic).value.items as List;
      final studentItems = (s as dynamic).value.items as List;
      expect(teacherItems.length, 2);
      expect(teacherItems.every((c) => c.joinCode != null), isTrue);
      expect(studentItems.length, 1);
      expect(studentItems.every((c) => c.joinCode == null), isTrue);
    });
  });

  group('CoursesBloc', () {
    blocTest<CoursesBloc, CoursesState>(
      'charge les cours (loading puis content)',
      build: () => CoursesBloc(repo(UserRole.teacher)),
      act: (b) => b.add(const CoursesStarted()),
      wait: const Duration(milliseconds: 500),
      verify: (b) {
        expect(b.state.status, ViewStatus.content);
        expect(b.state.courses.length, 2);
      },
    );

    blocTest<CoursesBloc, CoursesState>(
      'recherche sans résultat => empty',
      build: () => CoursesBloc(repo(UserRole.teacher)),
      act: (b) => b.add(const CoursesSearchChanged('zzz')),
      wait: const Duration(milliseconds: 1200),
      verify: (b) => expect(b.state.status, ViewStatus.empty),
    );
  });

  group('JoinCourseCubit', () {
    test('code vide => erreur de champ, sans appel', () async {
      final c = JoinCourseCubit(repo(UserRole.student));
      await c.submit('  ');
      expect(c.state.status, JoinStatus.failure);
      expect(c.state.codeError, isNotNull);
    });

    test('code inconnu => message 404 lisible', () async {
      final c = JoinCourseCubit(repo(UserRole.student));
      await c.submit('NOPE');
      expect(c.state.failure, isA<NotFoundFailure>());
      expect(c.state.codeError, contains('code'));
    });

    test('nouveau code => succès avec l\'id du cours', () async {
      final c = JoinCourseCubit(repo(UserRole.student));
      await c.submit('m3p9zd');
      expect(c.state.status, JoinStatus.success);
      expect(c.state.joinedCourseId, 'course-2');
    });

    test('rejoindre deux fois est idempotent (pas de 409)', () async {
      final r = repo(UserRole.student);
      final c = JoinCourseCubit(r);
      await c.submit('K7F2QX');
      expect(c.state.status, JoinStatus.success);
    });
  });

  group('CreateCourseCubit', () {
    test('nom vide => erreur sur le champ name', () async {
      final c = CreateCourseCubit(repo(UserRole.teacher));
      await c.submit(name: ' ');
      expect(c.state.fieldError('name'), isNotNull);
    });

    test('succès => cours créé avec un code', () async {
      final c = CreateCourseCubit(repo(UserRole.teacher));
      await c.submit(name: 'Réseaux', description: '');
      expect(c.state.status, CreateStatus.success);
      expect(c.state.created!.joinCode, isNotNull);
    });

    test('un étudiant ne peut pas créer (403)', () async {
      final c = CreateCourseCubit(repo(UserRole.student));
      await c.submit(name: 'Réseaux');
      expect(c.state.failure, isA<ForbiddenFailure>());
    });
  });
}
