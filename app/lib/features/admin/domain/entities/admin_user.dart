import 'package:equatable/equatable.dart';

enum ManagedUserRole { student, teacher, admin }

class AdminUser extends Equatable {
  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
  });

  final String id;
  final String name;
  final String email;
  final ManagedUserRole role;
  final bool isActive;

  AdminUser copyWith({ManagedUserRole? role, bool? isActive}) => AdminUser(
        id: id,
        name: name,
        email: email,
        role: role ?? this.role,
        isActive: isActive ?? this.isActive,
      );

  @override
  List<Object?> get props => [id, name, email, role, isActive];
}
