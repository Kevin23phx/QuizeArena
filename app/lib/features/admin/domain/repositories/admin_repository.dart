import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';

import '../entities/admin_user.dart';
import '../entities/role_request.dart';

abstract interface class AdminRepository {
  Future<Result<Paginated<AdminUser>>> listUsers({
    required int page,
    required int limit,
    String? query,
  });

  Future<Result<Paginated<RoleRequest>>> listRoleRequests({
    required int page,
    required int limit,
  });

  Future<Result<AdminUser>> updateUserRole({
    required String userId,
    required ManagedUserRole role,
  });

  Future<Result<AdminUser>> updateUserStatus({
    required String userId,
    required bool isActive,
  });

  Future<Result<void>> decideRoleRequest({
    required String requestId,
    required bool approve,
  });
}
