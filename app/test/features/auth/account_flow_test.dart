import 'package:flutter_test/flutter_test.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/role_request_status.dart';
import 'package:quizarena/core/session/session_cubit.dart';
import 'package:quizarena/core/storage/token_storage.dart';
import 'package:quizarena/features/admin/data/in_memory_admin_repository.dart';
import 'package:quizarena/features/auth/data/demo/demo_accounts_store.dart';
import 'package:quizarena/features/auth/data/in_memory_auth_repository.dart';
import 'package:quizarena/features/auth/presentation/bloc/account_cubit.dart';

import '../../support/memory_token_storage.dart';

/// Parcours complet : inscription (étudiant) -> demande -> décision admin ->
/// le rôle de l'étudiant change et la session s'aligne.
void main() {
  late MemoryTokenStorage storage;
  late SessionCubit session;
  late DemoAccountsStore store;
  late InMemoryAuthRepository auth;
  late InMemoryAdminRepository admin;

  setUp(() {
    storage = MemoryTokenStorage();
    session = SessionCubit(storage);
    store = DemoAccountsStore(() {
      final s = session.state;
      return s is SessionAuthenticated ? s.role : null;
    });
    auth = InMemoryAuthRepository(storage, store);
    admin = InMemoryAdminRepository(store);
  });

  tearDown(() => session.close());

  Future<void> registerStudent() async {
    final r = await auth.register(
      name: 'Nouvel Étudiant',
      email: 'nouveau@demo.com',
      password: 'password123',
    );
    expect(r, isA<Ok>());
    session.signedIn(UserRole.student);
  }

  Future<String> pendingRequestIdOfNewStudent() async {
    await auth.login(email: 'admin@demo.com', password: 'password123');
    session.signedIn(UserRole.admin);
    final list = await admin.listRequests(page: 1, limit: 50);
    final items = (list as Ok<dynamic>).value.items as List;
    return items.firstWhere((r) => r.email == 'nouveau@demo.com').id as String;
  }

  Future<void> backToStudent() async {
    await auth.login(email: 'nouveau@demo.com', password: 'password123');
    session.signedIn(UserRole.student);
  }

  test('l\'inscription crée un compte ÉTUDIANT sans demande', () async {
    await registerStudent();
    final me = (await auth.getMe() as Ok).value;
    expect(me.role, UserRole.student);
    expect(me.roleRequest, isNull);
    expect(me.canRequestTeacher, isTrue);
  });

  test('demande enseignant : en attente, pas de doublon possible', () async {
    await registerStudent();
    final first = await auth.requestTeacherRole();
    expect((first as Ok).value.status, RoleRequestStatus.pending);

    final second = await auth.requestTeacherRole();
    expect((second as Err).failure, isA<ConflictFailure>());
    final me = (await auth.getMe() as Ok).value;
    expect(me.canRequestTeacher, isFalse);
  });

  test('un étudiant ne peut PAS utiliser l\'espace admin (403)', () async {
    await registerStudent();
    final r = await admin.listRequests(page: 1, limit: 20);
    expect((r as Err).failure, isA<ForbiddenFailure>());
    final d = await admin.decide('req-1', approve: true);
    expect((d as Err).failure, isA<ForbiddenFailure>());
    final u = await admin.setRole('student-1', UserRole.teacher);
    expect((u as Err).failure, isA<ForbiddenFailure>());
  });

  test('ACCEPTATION : l\'étudiant devient enseignant et la session suit',
      () async {
    await registerStudent();
    await auth.requestTeacherRole();

    // l'étudiant ouvre son profil : demande en attente
    final cubit = AccountCubit(auth, session);
    await cubit.load();
    expect(cubit.state.account!.roleRequest!.status, RoleRequestStatus.pending);

    final id = await pendingRequestIdOfNewStudent();
    expect(await admin.decide(id, approve: true), isA<Ok>());

    await backToStudent();
    await cubit.load(); // rafraîchissement du profil
    expect(cubit.state.account!.role, UserRole.teacher);
    expect(session.state, const SessionAuthenticated(UserRole.teacher));
    expect(cubit.state.notice, contains('enseignant'));
    expect(storage.role, UserRole.teacher);
    await cubit.close();
  });

  test('REFUS : reste étudiant et peut refaire une demande', () async {
    await registerStudent();
    await auth.requestTeacherRole();
    final id = await pendingRequestIdOfNewStudent();
    await admin.decide(id, approve: false);

    await backToStudent();
    final me = (await auth.getMe() as Ok).value;
    expect(me.role, UserRole.student);
    expect(me.roleRequest!.status, RoleRequestStatus.rejected);
    expect(me.canRequestTeacher, isTrue);
    expect(await auth.requestTeacherRole(), isA<Ok>());
  });

  test('décider deux fois la même demande : 409', () async {
    await registerStudent();
    await auth.requestTeacherRole();
    final id = await pendingRequestIdOfNewStudent();
    await admin.decide(id, approve: true);
    final again = await admin.decide(id, approve: false);
    expect((again as Err).failure, isA<ConflictFailure>());
  });

  test('l\'administrateur ne peut changer ni un admin ni vers admin', () async {
    await auth.login(email: 'admin@demo.com', password: 'password123');
    session.signedIn(UserRole.admin);

    final toAdmin = await admin.setRole('student-1', UserRole.admin);
    expect((toAdmin as Err).failure, isA<ValidationFailure>());
    final onAdmin = await admin.setRole('admin-1', UserRole.student);
    expect((onAdmin as Err).failure, isA<ForbiddenFailure>());
  });

  test('changement direct par l\'admin : étudiant -> enseignant -> étudiant',
      () async {
    await auth.login(email: 'admin@demo.com', password: 'password123');
    session.signedIn(UserRole.admin);
    final up = await admin.setRole('student-3', UserRole.teacher);
    expect((up as Ok).value.role, UserRole.teacher);
    final down = await admin.setRole('student-3', UserRole.student);
    expect((down as Ok).value.role, UserRole.student);
  });

  test('SessionCubit.roleChanged ignore un rôle identique ou sans session',
      () async {
    await session.roleChanged(UserRole.teacher);
    expect(session.state, isA<SessionUnknown>());
    session.signedIn(UserRole.student);
    await session.roleChanged(UserRole.student);
    expect(session.state, const SessionAuthenticated(UserRole.student));
  });
}
