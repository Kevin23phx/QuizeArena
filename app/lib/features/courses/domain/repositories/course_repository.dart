import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';

import '../entities/course.dart';

/// Contrat du domaine (aucune dépendance à Flutter ni à Dio), aligné sur le
/// contrat OpenAPI Courses validé par le groupe.
abstract interface class CourseRepository {
  /// Un enseignant reçoit ses cours ; un étudiant, ceux dont il est membre.
  Future<Result<Paginated<Course>>> listCourses({
    required int page,
    required int limit,
    String? query,
  });

  /// 404 si le cours n'existe pas OU n'est pas accessible.
  Future<Result<Course>> getCourse(String courseId);

  /// Réservé à l'enseignant ; le code est généré par le serveur.
  Future<Result<Course>> createCourse({
    required String name,
    String? description,
  });

  /// Réservé à l'étudiant. Idempotent : déjà membre = succès (200).
  Future<Result<CourseMembership>> joinCourse(String joinCode);
}
