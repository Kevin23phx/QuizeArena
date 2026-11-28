import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';
import 'package:quizarena/core/storage/token_storage.dart';

import '../../domain/entities/course.dart';
import '../../domain/repositories/course_repository.dart';

/// Implémentation de DÉMONSTRATION (sans réseau), activée avec
///   flutter run --dart-define=USE_FAKE_DATA=true
/// Elle reproduit les règles du contrat : seul l'enseignant voit `joinCode`,
/// l'étudiant ne voit que ses cours, rejoindre est idempotent, code inconnu = 404.
///
/// Codes de démo : K7F2QX (déjà membre) et M3P9ZD (nouveau pour l'étudiant).
class InMemoryCourseRepository implements CourseRepository {
  InMemoryCourseRepository(this._role);

  final UserRole? Function() _role;

  final List<Course> _courses = [
    Course(
      id: 'course-1',
      name: 'Développement mobile',
      description: 'Flutter, BLoC et Clean Architecture.',
      teacherId: 'teacher-1',
      createdAt: DateTime.utc(2026, 9, 1),
      joinCode: 'K7F2QX',
    ),
    Course(
      id: 'course-2',
      name: 'Bases de données',
      description: 'Modélisation et MongoDB.',
      teacherId: 'teacher-1',
      createdAt: DateTime.utc(2026, 9, 2),
      joinCode: 'M3P9ZD',
    ),
  ];
  final Set<String> _joined = {'course-1'};
  int _next = 3;

  bool get _isTeacher => _role() == UserRole.teacher;

  Future<void> _latency() =>
      Future<void>.delayed(const Duration(milliseconds: 300));

  /// Vue du cours selon le rôle : le code est retiré pour un étudiant.
  Course _view(Course c) {
    if (_isTeacher) return c;
    return Course(
      id: c.id,
      name: c.name,
      description: c.description,
      teacherId: c.teacherId,
      createdAt: c.createdAt,
    );
  }

  List<Course> get _visible => [
        for (final c in _courses)
          if (_isTeacher || _joined.contains(c.id)) c,
      ];

  @override
  Future<Result<Paginated<Course>>> listCourses({
    required int page,
    required int limit,
    String? query,
  }) async {
    await _latency();
    final needle = (query ?? '').toLowerCase();
    final all = [
      for (final c in _visible)
        if (needle.isEmpty || c.name.toLowerCase().contains(needle)) _view(c),
    ];
    final start = ((page - 1) * limit).clamp(0, all.length);
    final end = (start + limit).clamp(0, all.length);
    return Ok(Paginated<Course>(
      items: all.sublist(start, end),
      page: page,
      limit: limit,
      total: all.length,
    ),);
  }

  @override
  Future<Result<Course>> getCourse(String courseId) async {
    await _latency();
    for (final c in _visible) {
      if (c.id == courseId) return Ok(_view(c));
    }
    return const Err(NotFoundFailure('Cours introuvable.'));
  }

  @override
  Future<Result<Course>> createCourse({
    required String name,
    String? description,
  }) async {
    await _latency();
    if (!_isTeacher) {
      return const Err(ForbiddenFailure('Réservé aux enseignants.'));
    }
    if (name.trim().isEmpty) {
      return const Err(ValidationFailure(
        fieldErrors: {'name': 'Le nom du cours est requis.'},
      ),);
    }
    final id = 'course-${_next++}';
    final course = Course(
      id: id,
      name: name.trim(),
      description: description,
      teacherId: 'teacher-1',
      createdAt: DateTime.now().toUtc(),
      joinCode: 'NEW${_next.toString().padLeft(5, '0')}',
    );
    _courses.add(course);
    return Ok(course);
  }

  @override
  Future<Result<CourseMembership>> joinCourse(String joinCode) async {
    await _latency();
    if (_isTeacher) {
      return const Err(ForbiddenFailure('Réservé aux étudiants.'));
    }
    final code = joinCode.trim().toUpperCase();
    if (code.isEmpty) {
      return const Err(ValidationFailure(
        fieldErrors: {'joinCode': 'Le code est requis.'},
      ),);
    }
    for (final c in _courses) {
      if (c.joinCode == code) {
        _joined.add(c.id);
        return Ok(CourseMembership(
          courseId: c.id,
          studentId: 'student-1',
          joinedAt: DateTime.now().toUtc(),
        ),);
      }
    }
    return const Err(NotFoundFailure('Aucun cours ne correspond à ce code.'));
  }
}
