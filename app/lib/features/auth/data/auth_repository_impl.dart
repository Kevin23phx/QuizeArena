import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/request_guard.dart';
import 'package:quizarena/core/storage/token_storage.dart';

import '../domain/entities/auth_session.dart';
import '../domain/repositories/auth_repository.dart';
import 'auth_json.dart';
import 'auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remote, this._storage);

  final AuthRemoteDataSource _remote;
  final TokenStorage _storage;

  Future<AuthSession> _persist(Map<String, dynamic> json) async {
    final session = authSessionFromJson(json);
    await _storage.saveSession(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
      role: session.role,
    );
    return session;
  }

  @override
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
  }) =>
      guardRequest(() async => _persist(await _remote.login(email, password)));

  @override
  Future<Result<AuthSession>> register({
    required String name,
    required String email,
    required String password,
  }) =>
      guardRequest(
        () async => _persist(await _remote.register(name, email, password)),
      );
}
