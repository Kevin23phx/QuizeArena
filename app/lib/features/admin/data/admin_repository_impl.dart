import 'package:dio/dio.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';
import 'package:quizarena/core/network/request_guard.dart';
import 'package:quizarena/core/storage/token_storage.dart';

import '../domain/entities/admin_entities.dart';
import '../domain/repositories/admin_repository.dart';
import 'admin_json.dart';

class AdminRepositoryImpl implements AdminRepository {
  AdminRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<Result<Paginated<RoleRequestItem>>> listRequests({
    required int page,
    required int limit,
  }) =>
      guardRequest(() async {
        final res = await _dio.get<Map<String, dynamic>>(
          '/admin/role-requests',
          queryParameters: {'status': 'pending', 'page': page, 'limit': limit},
        );
        return Paginated<RoleRequestItem>.fromEnvelope(
          res.data!,
          roleRequestItemFromJson,
        );
      });

  @override
  Future<Result<void>> decide(String requestId, {required bool approve}) =>
      guardRequest(() async {
        await _dio.post<void>(
          '/admin/role-requests/$requestId/decision',
          data: {'decision': approve ? 'approve' : 'reject'},
        );
      });

  @override
  Future<Result<Paginated<AdminUser>>> listUsers({
    required int page,
    required int limit,
    String? query,
  }) =>
      guardRequest(() async {
        final res = await _dio.get<Map<String, dynamic>>(
          '/admin/users',
          queryParameters: {
            'page': page,
            'limit': limit,
            if (query != null && query.isNotEmpty) 'q': query,
          },
        );
        return Paginated<AdminUser>.fromEnvelope(res.data!, adminUserFromJson);
      });

  @override
  Future<Result<AdminUser>> setRole(String userId, UserRole role) =>
      guardRequest(() async {
        final res = await _dio.patch<Map<String, dynamic>>(
          '/admin/users/$userId/role',
          data: {'role': role.name},
        );
        return adminUserFromJson(res.data!['data'] as Map<String, dynamic>);
      });
}
