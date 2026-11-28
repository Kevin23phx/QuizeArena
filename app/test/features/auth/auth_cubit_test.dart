
import 'package:flutter_test/flutter_test.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/session/session_cubit.dart';
import 'package:quizarena/core/storage/token_storage.dart';
import 'package:quizarena/features/auth/data/in_memory_auth_repository.dart';
import 'package:quizarena/features/auth/data/demo/demo_accounts_store.dart';
import 'package:quizarena/features/auth/presentation/bloc/auth_cubit.dart';

import '../../support/memory_token_storage.dart';

void main() {
  late MemoryTokenStorage storage;
  late SessionCubit session;
  late AuthCubit cubit;

  setUp(() {
    storage = MemoryTokenStorage();
    session = SessionCubit(storage);

    final store = DemoAccountsStore(() => null);
    cubit = AuthCubit(
      InMemoryAuthRepository(storage, store),
      session,
    );
  });

  tearDown(() async {
    await cubit.close();
    await session.close();
  });

  test('e-mail invalide et mot de passe court : erreurs par champ, sans appel',
      () async {
    await cubit.submit(email: 'pas-un-mail', password: 'court');

    expect(cubit.state.status, AuthStatus.failure);
    expect(cubit.state.fieldError('email'), isNotNull);
    expect(cubit.state.fieldError('password'), '8 caractères minimum');
    expect(session.state, isA<SessionUnknown>());
  });

  test('inscription : le nom est requis', () async {
    cubit.setMode(AuthMode.register);

    await cubit.submit(
      email: 'a@b.co',
      password: 'password123',
    );

    expect(cubit.state.fieldError('name'), isNotNull);
  });

  test('mauvais identifiants : message général, session inchangée', () async {
    await cubit.submit(
      email: 'student@demo.com',
      password: 'mauvais-mdp-1',
    );

    expect(cubit.state.failure, isA<UnauthorizedFailure>());
    expect(cubit.state.generalError, contains('incorrect'));
    expect(session.state, isNot(isA<SessionAuthenticated>()));
  });

  test('connexion enseignant : session authentifiée et jetons stockés',
      () async {
    await cubit.submit(
      email: 'teacher@demo.com',
      password: 'password123',
    );

    expect(cubit.state.status, AuthStatus.success);
    expect(session.state, const SessionAuthenticated(UserRole.teacher));
    expect(storage.refresh, isNotNull);
  });

  test('inscription : crée toujours un compte étudiant', () async {
    cubit.setMode(AuthMode.register);

    await cubit.submit(
      name: 'Nouvel Étudiant',
      email: 'nouveau@demo.com',
      password: 'password123',
    );

    expect(session.state, const SessionAuthenticated(UserRole.student));
  });

  test('inscription avec un e-mail déjà pris : erreur sur le champ e-mail',
      () async {
    cubit.setMode(AuthMode.register);

    await cubit.submit(
      name: 'X',
      email: 'student@demo.com',
      password: 'password123',
    );

    expect(cubit.state.fieldError('email'), contains('déjà'));
  });

  test('changer de mode efface les erreurs', () async {
    await cubit.submit(email: 'x', password: 'y');

    cubit.setMode(AuthMode.register);

    expect(cubit.state.failure, isNull);
  });
}
