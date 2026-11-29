import 'package:equatable/equatable.dart';

enum RoleRequestStatus { pending, approved, rejected }

class RoleRequest extends Equatable {
  const RoleRequest({
    required this.id,
    required this.userId,
    required this.userName,
    required this.email,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String userName;
  final String email;
  final RoleRequestStatus status;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, userId, userName, email, status, createdAt];
}
