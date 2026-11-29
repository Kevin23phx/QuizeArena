import 'package:dio/dio.dart';

class AdminRemoteDataSource {
  AdminRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> listUsers({
    required int page,
    required int limit,
    String? query,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/admin/users',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (query != null && query.isNotEmpty) 'q': query,
      },
    );
    return response.data!;
  }

  Future<Map<String, dynamic>> listRoleRequests({
    required int page,
    required int limit,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/admin/role-requests',
      queryParameters: {'status': 'pending', 'page': page, 'limit': limit},
    );
    return response.data!;
  }

  Future<Map<String, dynamic>> updateUserRole({
    required String userId,
    required String role,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/admin/users/$userId/role',
      data: {'role': role},
    );
    return response.data!;
  }

  Future<Map<String, dynamic>> updateUserStatus({
    required String userId,
    required bool isActive,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/admin/users/$userId/status',
      data: {'isActive': isActive},
    );
    return response.data!;
  }

  Future<void> decideRoleRequest({
    required String requestId,
    required bool approve,
  }) async {
    await _dio.post<void>(
      '/admin/role-requests/$requestId/decision',
      data: {'decision': approve ? 'approve' : 'reject'},
    );
  }
}
