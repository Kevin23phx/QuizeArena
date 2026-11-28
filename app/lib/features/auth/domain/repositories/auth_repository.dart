import 'package:quizarena/core/error/result.dart';

import '../entities/auth_session.dart';

/// Contrat du domaine. Les implémentations persistent les jetons dans le
/// stockage sécurisé ; l'appelant (AuthCubit) informe ensuite SessionCubit.
abstract interface class AuthRepository {
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
  });

  /// Crée un compte ÉTUDIANT (les comptes enseignant sont créés par invitation).
  Future<Result<AuthSession>> register({
    required String name,
    required String email,
    required String password,
  });
}
