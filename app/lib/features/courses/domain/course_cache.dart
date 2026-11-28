import 'entities/course.dart';

/// Cache de la première page de la liste des cours (stratégie
/// « cache puis réseau » : on affiche tout de suite le dernier état connu,
/// puis le réseau le remplace).
///
/// Implémentation en mémoire : il survit aux changements d'écran mais pas au
/// redémarrage de l'app. Il est vidé à la déconnexion pour ne jamais montrer
/// les cours d'un autre compte.
abstract interface class CourseCache {
  List<Course>? read();
  void write(List<Course> courses);
  void clear();
}

class InMemoryCourseCache implements CourseCache {
  List<Course>? _courses;

  @override
  List<Course>? read() => _courses == null ? null : List.of(_courses!);

  @override
  void write(List<Course> courses) => _courses = List.of(courses);

  @override
  void clear() => _courses = null;
}
