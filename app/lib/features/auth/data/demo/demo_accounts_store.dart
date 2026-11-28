import 'package:quizarena/core/role_request_status.dart';
import 'package:quizarena/core/storage/token_storage.dart';

/// ÉTAT DE DÉMONSTRATION des comptes (USE_FAKE_DATA=true) : joue le rôle du
/// serveur pour l'authentification, les demandes enseignant et l'espace admin.
class DemoUser {
  DemoUser({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.role,
  });

  final String id;
  final String name;
  final String email;
  final String password;
  UserRole role;
}

class DemoRoleRequest {
  DemoRoleRequest({
    required this.id,
    required this.userId,
    required this.createdAt,
    this.status = RoleRequestStatus.pending,
  });

  final String id;
  final String userId;
  final DateTime createdAt;
  RoleRequestStatus status;
}

class DemoAccountsStore {
  DemoAccountsStore(this._sessionRole) {
    users.addAll([
      DemoUser(
        id: 'admin-1',
        name: 'Administrateur',
        email: 'admin@demo.com',
        password: 'password123',
        role: UserRole.admin,
      ),
      DemoUser(
        id: 'teacher-1',
        name: 'Prof. Démo',
        email: 'teacher@demo.com',
        password: 'password123',
        role: UserRole.teacher,
      ),
      DemoUser(
        id: 'student-1',
        name: 'Aminata S.',
        email: 'student@demo.com',
        password: 'password123',
        role: UserRole.student,
      ),
      DemoUser(
        id: 'student-2',
        name: 'Issouf K.',
        email: 'issouf@demo.com',
        password: 'password123',
        role: UserRole.student,
      ),
      DemoUser(
        id: 'student-3',
        name: 'Fatou O.',
        email: 'fatou@demo.com',
        password: 'password123',
        role: UserRole.student,
      ),
    ]);
    // Une demande déjà en attente pour que l'espace admin ne soit pas vide.
    requests.add(DemoRoleRequest(
      id: 'req-1',
      userId: 'student-2',
      createdAt: DateTime.now().subtract(const Duration(hours: 5)),
    ));
  }

  final UserRole? Function() _sessionRole;

  final List<DemoUser> users = [];
  final List<DemoRoleRequest> requests = [];
  String? currentId;
  int _nextUser = 100;
  int _nextRequest = 100;

  String nextUserId() => 'user-${_nextUser++}';
  String nextRequestId() => 'req-${_nextRequest++}';

  DemoUser? byId(String id) {
    for (final u in users) {
      if (u.id == id) return u;
    }
    return null;
  }

  DemoUser? byEmail(String email) {
    final key = email.trim().toLowerCase();
    for (final u in users) {
      if (u.email == key) return u;
    }
    return null;
  }

  /// Utilisateur connecté. Après un redémarrage de l'app en démo, la session
  /// restaurée n'a que son rôle : on retombe sur le premier compte de ce rôle.
  DemoUser? get current {
    final id = currentId;
    if (id != null) return byId(id);
    final role = _sessionRole();
    if (role == null) return null;
    for (final u in users) {
      if (u.role == role) return u;
    }
    return null;
  }

  DemoRoleRequest? latestRequestOf(String userId) {
    DemoRoleRequest? latest;
    for (final r in requests) {
      if (r.userId == userId &&
          (latest == null || r.createdAt.isAfter(latest.createdAt))) {
        latest = r;
      }
    }
    return latest;
  }
}
