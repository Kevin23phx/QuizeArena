import '../../domain/entities/admin_user.dart';
import '../../domain/entities/role_request.dart';

AdminUser adminUserFromJson(Map<String, dynamic> json) => AdminUser(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      role: ManagedUserRole.values.byName(json['role'] as String),
      isActive: json['isActive'] as bool,
    );

RoleRequest roleRequestFromJson(Map<String, dynamic> json) => RoleRequest(
      id: json['id'] as String,
      userId: json['userId'] as String,
      userName: json['userName'] as String,
      email: json['email'] as String,
      status: RoleRequestStatus.values.byName(json['status'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
