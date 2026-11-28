import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';
import 'package:quizarena/core/storage/token_storage.dart';

import '../entities/admin_entities.dart';

/// Espace administrateur. Toutes les opérations exigent le rôle `admin`
/// (403 sinon) : le serveur est l'autorité, l'app ne fait que masquer l'écran.
abstract interface class AdminRepository {
  /// Demandes de passage enseignant, par défaut celles en attente.
  Future<Result<Paginated<RoleRequestItem>>> listRequests({
    required int page,
    required int limit,
  });

  /// Accepte (le compte devient enseignant) ou refuse. 409 si déjà traitée.
  Future<Result<void>> decide(String requestId, {required bool approve});

  Future<Result<Paginated<AdminUser>>> listUsers({
    required int page,
    required int limit,
    String? query,
  });

  /// Change le rôle d'un compte (student <-> teacher). 403 pour un compte
  /// administrateur ; 422 pour un rôle non autorisé (jamais `admin`).
  Future<Result<AdminUser>> setRole(String userId, UserRole role);
}
