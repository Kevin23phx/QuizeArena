import 'package:quizarena/core/error/result.dart';

import '../entities/account.dart';

abstract interface class AccountRepository {
  /// Compte courant, rôle à jour et dernière demande enseignant.
  Future<Result<Account>> getMe();

  /// Demande le statut enseignant (étudiant uniquement). 409 si une demande
  /// est déjà en attente ou si le compte est déjà enseignant.
  Future<Result<RoleRequestInfo>> requestTeacherRole();
}
