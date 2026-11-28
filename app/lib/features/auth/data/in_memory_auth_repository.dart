import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/role_request_status.dart';
import 'package:quizarena/core/storage/token_storage.dart';

import '../domain/entities/account.dart';
import '../domain/entities/auth_session.dart';
import '../domain/repositories/account_repository.dart';
import '../domain/repositories/auth_repository.dart';
import 'demo/demo_accounts_store.dart';

/// Implémentation de DÉMONSTRATION (USE_FAKE_DATA=true).
/// Comptes (mot de passe `password123`) : admin@demo.com, teacher@demo.com,
/// student@demo.com, issouf@demo.com, fatou@demo.com.
class InMemoryAuthRepository implements AuthRepository, AccountRepository {
  InMemoryAuthRepository(this._storage, this._store);

  final TokenStorage _storage;
  final DemoAccountsStore _store;

  Future<void> _latency() =>
      Future<void>.delayed(const Duration(milliseconds: 400));

  Future<AuthSession> _open(DemoUser user) async {
    _store.currentId = user.id;
    final session = AuthSession(
      userId: user.id,
      name: user.name,
      email: user.email,
      role: user.role,
      accessToken: 'demo-access',
      refreshToken: 'demo-refresh',
    );
    await _storage.saveSession(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
      role: user.role,
    );
    return session;
  }

  @override
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
  }) async {
    await _latency();
    final user = _store.byEmail(email);
    if (user == null || user.password != password) {
      return const Err(UnauthorizedFailure('E-mail ou mot de passe incorrect.'));
    }
    return Ok(await _open(user));
  }

  @override
  Future<Result<AuthSession>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await _latency();
    if (_store.byEmail(email) != null) {
      return const Err(ValidationFailure(
        fieldErrors: {'email': 'Cet e-mail est déjà utilisé.'},
      ));
    }
    // Toute inscription crée un compte ÉTUDIANT.
    final user = DemoUser(
      id: _store.nextUserId(),
      name: name.trim(),
      email: email.trim().toLowerCase(),
      password: password,
      role: UserRole.student,
    );
    _store.users.add(user);
    return Ok(await _open(user));
  }

  // --- compte courant ---

  Account _accountOf(DemoUser user) {
    final request = _store.latestRequestOf(user.id);
    return Account(
      id: user.id,
      name: user.name,
      email: user.email,
      role: user.role,
      roleRequest: request == null
          ? null
          : RoleRequestInfo(
              id: request.id,
              status: request.status,
              createdAt: request.createdAt,
            ),
    );
  }

  @override
  Future<Result<Account>> getMe() async {
    await _latency();
    final user = _store.current;
    if (user == null) return const Err(UnauthorizedFailure());
    return Ok(_accountOf(user));
  }

  @override
  Future<Result<RoleRequestInfo>> requestTeacherRole() async {
    await _latency();
    final user = _store.current;
    if (user == null) return const Err(UnauthorizedFailure());
    if (user.role != UserRole.student) {
      return const Err(ConflictFailure('Ce compte n\'est pas un compte étudiant.'));
    }
    final latest = _store.latestRequestOf(user.id);
    if (latest?.status == RoleRequestStatus.pending) {
      return const Err(ConflictFailure('Une demande est déjà en attente.'));
    }
    final request = DemoRoleRequest(
      id: _store.nextRequestId(),
      userId: user.id,
      createdAt: DateTime.now(),
    );
    _store.requests.add(request);
    return Ok(RoleRequestInfo(
      id: request.id,
      status: request.status,
      createdAt: request.createdAt,
    ));
  }
}
