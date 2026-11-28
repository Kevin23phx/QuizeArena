import 'package:equatable/equatable.dart';
import 'package:quizarena/core/role_request_status.dart';
import 'package:quizarena/core/storage/token_storage.dart';

class AdminUser extends Equatable {
  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;

  AdminUser withRole(UserRole role) =>
      AdminUser(id: id, name: name, email: email, role: role);

  /// Un administrateur n'est jamais modifiable depuis l'app (comptes seed).
  bool get canChangeRole => role != UserRole.admin;

  @override
  List<Object?> get props => [id, name, email, role];
}

class RoleRequestItem extends Equatable {
  const RoleRequestItem({
    required this.id,
    required this.userId,
    required this.userName,
    required this.email,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String userName;
  final String email;
  final RoleRequestStatus status;
  final DateTime createdAt;

  @override
  List<Object?> get props =>
      [id, userId, userName, email, status, createdAt];
}
