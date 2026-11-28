/// Chemins des écrans de la feature courses.
/// ATTENTION à l'ordre dans le router : `/courses/join` et `/courses/new` doivent être déclarés
/// AVANT `/courses/:courseId`, sinon « join » serait lu comme un identifiant.
abstract final class CoursePaths {
  static const join = '/courses/join';
  static const create = '/courses/new';
  static String detail(String courseId) => '/courses/$courseId';

  static const detailPattern = '/courses/:courseId';
}
