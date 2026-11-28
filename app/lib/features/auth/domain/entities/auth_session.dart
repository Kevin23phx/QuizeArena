import 'package:equatable/equatable.dart';
import 'package:quizarena/core/storage/token_storage.dart';

class AuthSession extends Equatable {
  const AuthSession({
    required this.userId,
    required this.name,
    required this.email,
    required this.role,
    required this.accessToken,
    required this.refreshToken,
  });

  final String userId;
  final String name;
  final String email;
  final UserRole role;
  final String accessToken;
  final String refreshToken;

  @override
  List<Object?> get props =>
      [userId, name, email, role, accessToken, refreshToken];
}
