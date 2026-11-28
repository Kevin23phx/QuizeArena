import 'package:quizarena/core/storage/token_storage.dart';

/// Faux stockage de jetons pour les tests (aucun Keychain/Keystore).
class MemoryTokenStorage implements TokenStorage {
  String? access;
  String? refresh;
  UserRole? role;

  @override
  Future<void> clear() async => access = refresh = role = null;

  @override
  Future<String?> readAccessToken() async => access;

  @override
  Future<String?> readRefreshToken() async => refresh;

  @override
  Future<UserRole?> readRole() async => role;

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required UserRole role,
  }) async {
    access = accessToken;
    refresh = refreshToken;
    this.role = role;
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    access = accessToken;
    refresh = refreshToken;
  }
}
