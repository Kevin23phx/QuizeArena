import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';
import 'package:quizarena/core/role_request_status.dart';
import 'package:quizarena/core/storage/token_storage.dart';
import 'package:quizarena/features/auth/data/demo/demo_accounts_store.dart';

import '../domain/entities/admin_entities.dart';
import '../domain/repositories/admin_repository.dart';

/// DÉMONSTRATION : agit sur les mêmes comptes que la connexion, donc accepter
/// une demande change réellement le rôle du compte concerné.
class InMemoryAdminRepository implements AdminRepository {
  InMemoryAdminRepository(this._store);

  final DemoAccountsStore _store;

  Future<void> _latency() =>
      Future<void>.delayed(const Duration(milliseconds: 300));

  Failure? _guardAdmin() {
    final me = _store.current;
    return me?.role == UserRole.admin
        ? null
        : const ForbiddenFailure('Réservé aux administrateurs.');
  }

  Paginated<T> _page<T>(List<T> all, int page, int limit) {
    final start = ((page - 1) * limit).clamp(0, all.length);
    final end = (start + limit).clamp(0, all.length);
    return Paginated<T>(
      items: all.sublist(start, end),
      page: page,
      limit: limit,
      total: all.length,
    );
  }

  AdminUser _toUser(DemoUser u) =>
      AdminUser(id: u.id, name: u.name, email: u.email, role: u.role);

  @override
  Future<Result<Paginated<RoleRequestItem>>> listRequests({
    required int page,
    required int limit,
  }) async {
    await _latency();
    final denied = _guardAdmin();
    if (denied != null) return Err(denied);
    final pending = [
      for (final r in _store.requests)
        if (r.status == RoleRequestStatus.pending && _store.byId(r.userId) != null)
          RoleRequestItem(
            id: r.id,
            userId: r.userId,
            userName: _store.byId(r.userId)!.name,
            email: _store.byId(r.userId)!.email,
            status: r.status,
            createdAt: r.createdAt,
          ),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return Ok(_page(pending, page, limit));
  }

  @override
  Future<Result<void>> decide(String requestId, {required bool approve}) async {
    await _latency();
    final denied = _guardAdmin();
    if (denied != null) return Err(denied);
    for (final r in _store.requests) {
      if (r.id != requestId) continue;
      if (r.status != RoleRequestStatus.pending) {
        return const Err(ConflictFailure('Cette demande a déjà été traitée.'));
      }
      r.status =
          approve ? RoleRequestStatus.approved : RoleRequestStatus.rejected;
      if (approve) _store.byId(r.userId)?.role = UserRole.teacher;
      return const Ok<void>(null);
    }
    return const Err(NotFoundFailure('Demande introuvable.'));
  }

  @override
  Future<Result<Paginated<AdminUser>>> listUsers({
    required int page,
    required int limit,
    String? query,
  }) async {
    await _latency();
    final denied = _guardAdmin();
    if (denied != null) return Err(denied);
    final needle = (query ?? '').toLowerCase();
    final all = [
      for (final u in _store.users)
        if (needle.isEmpty ||
            u.name.toLowerCase().contains(needle) ||
            u.email.contains(needle))
          _toUser(u),
    ];
    return Ok(_page(all, page, limit));
  }

  @override
  Future<Result<AdminUser>> setRole(String userId, UserRole role) async {
    await _latency();
    final denied = _guardAdmin();
    if (denied != null) return Err(denied);
    if (role == UserRole.admin) {
      return const Err(ValidationFailure(
        fieldErrors: {'role': 'Le rôle administrateur ne peut pas être attribué.'},
      ));
    }
    final user = _store.byId(userId);
    if (user == null) return const Err(NotFoundFailure('Compte introuvable.'));
    if (user.role == UserRole.admin) {
      return const Err(ForbiddenFailure(
        'Un compte administrateur ne peut pas être modifié.',
      ));
    }
    user.role = role;
    // Passer en étudiant clôt une éventuelle demande approuvée : pas de reste.
    return Ok(_toUser(user));
  }
}
