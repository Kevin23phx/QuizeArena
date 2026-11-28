import 'package:flutter_test/flutter_test.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/session/session_cubit.dart';
import 'package:quizarena/core/storage/token_storage.dart';
import 'package:quizarena/core/widgets/state_view.dart';
import 'package:quizarena/features/admin/data/in_memory_admin_repository.dart';
import 'package:quizarena/features/admin/domain/entities/admin_entities.dart';
import 'package:quizarena/features/admin/presentation/bloc/role_requests_bloc.dart';
import 'package:quizarena/features/admin/presentation/bloc/users_bloc.dart';
import 'package:quizarena/features/auth/data/demo/demo_accounts_store.dart';
import 'package:quizarena/features/auth/data/in_memory_auth_repository.dart';

import '../../support/memory_token_storage.dart';

/// Admin dont les écritures peuvent échouer, pour tester les rollbacks.
class _Flaky extends InMemoryAdminRepository {
  _Flaky(super.store);

  bool fail = false;

  @override
  Future<Result<void>> decide(String requestId, {required bool approve}) async {
    if (fail) return const Err(NetworkFailure());
    return super.decide(requestId, approve: approve);
  }

  @override
  Future<Result<AdminUser>> setRole(String userId, UserRole role) async {
    if (fail) return const Err(NetworkFailure());
    return super.setRole(userId, role);
  }
}

void main() {
  late _Flaky repo;
  late DemoAccountsStore store;

  setUp(() async {
    final storage = MemoryTokenStorage();
    final session = SessionCubit(storage)..signedIn(UserRole.admin);
    store = DemoAccountsStore(() => UserRole.admin);
    await InMemoryAuthRepository(storage, store)
        .login(email: 'admin@demo.com', password: 'password123');
    repo = _Flaky(store);
    addTearDown(session.close);
  });

  group('RoleRequestsBloc', () {
    Future<RoleRequestsBloc> loaded() async {
      final b = RoleRequestsBloc(repo)..add(const RoleRequestsStarted());
      await b.stream.firstWhere((s) => s.status == ViewStatus.content);
      return b;
    }

    test('liste les demandes en attente', () async {
      final b = await loaded();
      expect(b.state.requests.single.userName, 'Issouf K.');
      await b.close();
    });

    test('acceptation OPTIMISTE : la demande disparaît avant la réponse',
        () async {
      final b = await loaded();
      b.add(const RoleRequestDecided('req-1', approve: true));
      final first = await b.stream.first;
      expect(first.requests, isEmpty);
      expect(first.status, ViewStatus.empty);
      await b.stream.firstWhere((s) => s.notice != null);
      expect(store.byId('student-2')!.role, UserRole.teacher);
      await b.close();
    });

    test('ROLLBACK : échec réseau, la demande revient dans la liste',
        () async {
      final b = await loaded();
      repo.fail = true;
      b.add(const RoleRequestDecided('req-1', approve: true));
      await b.stream.firstWhere((s) => s.notice != null);
      expect(b.state.requests.length, 1);
      expect(b.state.status, ViewStatus.content);
      expect(store.byId('student-2')!.role, UserRole.student);
      await b.close();
    });
  });

  group('UsersBloc', () {
    Future<UsersBloc> loaded() async {
      final b = UsersBloc(repo)..add(const UsersStarted());
      await b.stream.firstWhere((s) => s.status == ViewStatus.content);
      return b;
    }

    test('changement de rôle OPTIMISTE puis confirmé', () async {
      final b = await loaded();
      b.add(const UserRoleChangeRequested('student-1', UserRole.teacher));
      final first = await b.stream.first;
      expect(first.users.firstWhere((u) => u.id == 'student-1').role,
          UserRole.teacher);
      await b.stream.firstWhere((s) => s.notice != null);
      expect(store.byId('student-1')!.role, UserRole.teacher);
      await b.close();
    });

    test('ROLLBACK : le rôle précédent est rétabli si le serveur échoue',
        () async {
      final b = await loaded();
      repo.fail = true;
      b.add(const UserRoleChangeRequested('student-1', UserRole.teacher));
      await b.stream.firstWhere((s) => s.notice != null);
      expect(b.state.users.firstWhere((u) => u.id == 'student-1').role,
          UserRole.student);
      await b.close();
    });

    test('un administrateur n\'est pas modifiable depuis l\'app', () async {
      final b = await loaded();
      b.add(const UserRoleChangeRequested('admin-1', UserRole.student));
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(b.state.users.firstWhere((u) => u.id == 'admin-1').role,
          UserRole.admin);
      await b.close();
    });

    test('recherche par nom ou e-mail', () async {
      final b = await loaded();
      b.add(const UsersSearchChanged('fatou'));
      await b.stream.firstWhere((s) => s.users.length == 1 && s.status == ViewStatus.content);
      expect(b.state.users.single.name, 'Fatou O.');
      await b.close();
    });
  });
}
