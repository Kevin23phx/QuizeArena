import 'package:quizarena/core/role_request_status.dart';
import 'package:quizarena/core/storage/token_storage.dart';

import '../domain/entities/admin_entities.dart';

AdminUser adminUserFromJson(Map<String, dynamic> json) {
  final role = UserRole.parse(json['role'] as String?);
  if (role == null) throw const FormatException('Rôle inconnu');
  return AdminUser(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    role: role,
  );
}

RoleRequestItem roleRequestItemFromJson(Map<String, dynamic> json) {
  return RoleRequestItem(
    id: json['id'] as String,
    userId: json['userId'] as String,
    userName: json['userName'] as String,
    email: json['email'] as String,
    status: RoleRequestStatus.parse(json['status'] as String?),
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}
