import 'package:dio/dio.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/request_guard.dart';

import '../domain/entities/account.dart';
import '../domain/repositories/account_repository.dart';
import 'account_json.dart';

class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<Result<Account>> getMe() => guardRequest(() async {
        final res = await _dio.get<Map<String, dynamic>>('/me');
        return accountFromJson(res.data!['data'] as Map<String, dynamic>);
      });

  @override
  Future<Result<RoleRequestInfo>> requestTeacherRole() =>
      guardRequest(() async {
        final res = await _dio.post<Map<String, dynamic>>('/me/role-request');
        return roleRequestInfoFromJson(res.data!['data'] as Map<String, dynamic>);
      });
}
