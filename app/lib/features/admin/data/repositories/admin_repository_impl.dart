import 'package:dio/dio.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/failure_mapper.dart';
import 'package:quizarena/core/network/paginated.dart';

import '../../domain/entities/admin_user.dart';
import '../../domain/entities/role_request.dart';
import '../../domain/repositories/admin_repository.dart';
import '../datasources/admin_remote_datasource.dart';
import '../models/admin_json.dart';

class AdminRepositoryImpl implements AdminRepository {
  AdminRepositoryImpl(this._remote);

  final AdminRemoteDataSource _remote;

  @override
  Future<Result<Paginated<AdminUser>>> listUsers({
    required int page,
    required int limit,
    String? query,
  }) =>
      _guard(
        () async => Paginated<AdminUser>.fromEnvelope(
          await _remote.listUsers(page: page, limit: limit, query: query),
          adminUserFromJson,
        ),
      );

  @override
  Future<Result<Paginated<RoleRequest>>> listRoleRequests({
    required int page,
    required int limit,
  }) =>
      _guard(
        () async => Paginated<RoleRequest>.fromEnvelope(
          await _remote.listRoleRequests(page: page, limit: limit),
          roleRequestFromJson,
        ),
      );

  @override
  Future<Result<AdminUser>> updateUserRole({
    required String userId,
    required ManagedUserRole role,
  }) =>
      _guard(
        () async => adminUserFromJson(
          (await _remote.updateUserRole(
            userId: userId,
            role: role.name,
          ))['data'] as Map<String, dynamic>,
        ),
      );

  @override
  Future<Result<AdminUser>> updateUserStatus({
    required String userId,
    required bool isActive,
  }) =>
      _guard(
        () async => adminUserFromJson(
          (await _remote.updateUserStatus(
            userId: userId,
            isActive: isActive,
          ))['data'] as Map<String, dynamic>,
        ),
      );

  @override
  Future<Result<void>> decideRoleRequest({
    required String requestId,
    required bool approve,
  }) async {
    try {
      await _remote.decideRoleRequest(
        requestId: requestId,
        approve: approve,
      );
      return const Ok(null);
    } on DioException catch (error) {
      return Err(mapDioException(error));
    }
  }

  Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Ok(await action());
    } on DioException catch (error) {
      return Err(mapDioException(error));
    }
  }
}
