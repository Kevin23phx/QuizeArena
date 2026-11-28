import 'package:quizarena/core/role_request_status.dart';
import 'package:quizarena/core/storage/token_storage.dart';

import '../domain/entities/account.dart';

RoleRequestInfo roleRequestInfoFromJson(Map<String, dynamic> json) {
  return RoleRequestInfo(
    id: json['id'] as String,
    status: RoleRequestStatus.parse(json['status'] as String?),
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

/// { id, name, email, role, roleRequest: { id, status, createdAt } | null }
Account accountFromJson(Map<String, dynamic> json) {
  final role = UserRole.parse(json['role'] as String?);
  if (role == null) throw const FormatException('Rôle inconnu');
  final request = json['roleRequest'] as Map<String, dynamic>?;
  return Account(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    role: role,
    roleRequest: request == null ? null : roleRequestInfoFromJson(request),
  );
}
