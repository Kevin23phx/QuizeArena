import 'package:equatable/equatable.dart';
import 'package:quizarena/core/role_request_status.dart';
import 'package:quizarena/core/storage/token_storage.dart';

/// Demande de passage au statut enseignant, vue par son auteur.
class RoleRequestInfo extends Equatable {
  const RoleRequestInfo({
    required this.id,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final RoleRequestStatus status;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, status, createdAt];
}

/// Compte de l'utilisateur connecté (GET /me). Le rôle fait foi côté serveur :
/// l'app s'aligne dessus à chaque lecture.
class Account extends Equatable {
  const Account({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.roleRequest,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final RoleRequestInfo? roleRequest;

  bool get canRequestTeacher =>
      role == UserRole.student &&
      roleRequest?.status != RoleRequestStatus.pending;

  @override
  List<Object?> get props => [id, name, email, role, roleRequest];
}
