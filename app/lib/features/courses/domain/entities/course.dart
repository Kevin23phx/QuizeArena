import 'package:equatable/equatable.dart';

/// Cours, tel que défini par le contrat (CourseBase).
/// `joinCode` n'existe que pour l'enseignant propriétaire : un étudiant ne le
/// reçoit jamais, donc il est nul côté étudiant.
class Course extends Equatable {
  const Course({
    required this.id,
    required this.name,
    required this.teacherId,
    required this.createdAt,
    this.description,
    this.joinCode,
  });

  final String id;
  final String name;
  final String teacherId;
  final DateTime createdAt;
  final String? description;
  final String? joinCode;

  @override
  List<Object?> get props =>
      [id, name, teacherId, createdAt, description, joinCode];
}

class CourseMembership extends Equatable {
  const CourseMembership({
    required this.courseId,
    required this.studentId,
    required this.joinedAt,
  });

  final String courseId;
  final String studentId;
  final DateTime joinedAt;

  @override
  List<Object?> get props => [courseId, studentId, joinedAt];
}
