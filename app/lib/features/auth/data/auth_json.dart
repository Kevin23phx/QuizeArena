import 'package:quizarena/core/storage/token_storage.dart';

import '../domain/entities/auth_session.dart';

/// { accessToken, refreshToken, user: { id, name, email, role } }
AuthSession authSessionFromJson(Map<String, dynamic> json) {
  final user = json['user'] as Map<String, dynamic>;
  final role = UserRole.parse(user['role'] as String?);
  if (role == null) throw const FormatException('Rôle inconnu');
  return AuthSession(
    userId: user['id'] as String,
    name: user['name'] as String,
    email: user['email'] as String,
    role: role,
    accessToken: json['accessToken'] as String,
    refreshToken: json['refreshToken'] as String,
  );
}
