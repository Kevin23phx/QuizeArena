import 'package:dio/dio.dart';

import '../error/failure.dart';
import '../error/result.dart';
import 'failure_mapper.dart';

/// Exécute un appel réseau et convertit toute erreur en `Failure`.
/// À utiliser dans les repositories de la couche data : le domaine ne voit
/// jamais Dio ni d'exception.
Future<Result<T>> guardRequest<T>(Future<T> Function() action) async {
  try {
    return Ok<T>(await action());
  } on DioException catch (e) {
    return Err<T>(mapDioException(e));
  } on Object {
    // Réponse mal formée (champ manquant, mauvais type) : on ne plante pas l'UI.
    return Err<T>(const UnknownFailure('Réponse du serveur inattendue.'));
  }
}
