import 'package:flutter_test/flutter_test.dart';
import 'package:quizarena/core/router/app_router.dart';
import 'package:quizarena/core/session/session_cubit.dart';
import 'package:quizarena/core/storage/token_storage.dart';

void main() {
  group('redirectFor (garde d\'authentification)', () {
    test('session inconnue -> splash', () {
      expect(
        redirectFor(const SessionUnknown(), AppRoutes.home),
        AppRoutes.splash,
      );
      expect(redirectFor(const SessionUnknown(), AppRoutes.splash), isNull);
    });

    test('non connecté : route protégée -> accueil public', () {
      expect(
        redirectFor(const SessionUnauthenticated(), AppRoutes.home),
        AppRoutes.welcome,
      );
      expect(
        redirectFor(const SessionUnauthenticated(), AppRoutes.splash),
        AppRoutes.welcome,
      );
      expect(
        redirectFor(const SessionUnauthenticated(), AppRoutes.welcome),
        isNull,
      );
      expect(
        redirectFor(const SessionUnauthenticated(), AppRoutes.login),
        isNull,
      );
      expect(
        redirectFor(const SessionUnauthenticated(), AppRoutes.register),
        isNull,
      );
    });

    test('connecté : pages publiques -> home, routes protégées autorisées', () {
      const session = SessionAuthenticated(UserRole.student);
      expect(redirectFor(session, AppRoutes.login), AppRoutes.home);
      expect(redirectFor(session, AppRoutes.register), AppRoutes.home);
      expect(redirectFor(session, AppRoutes.welcome), AppRoutes.home);
      expect(redirectFor(session, AppRoutes.splash), AppRoutes.home);
      expect(redirectFor(session, AppRoutes.home), isNull);
    });

    test('admin : pages publiques et autres routes -> espace admin', () {
      const session = SessionAuthenticated(UserRole.admin);
      expect(redirectFor(session, AppRoutes.login), AppRoutes.admin);
      expect(redirectFor(session, AppRoutes.welcome), AppRoutes.admin);
      expect(redirectFor(session, AppRoutes.home), AppRoutes.admin);
      expect(redirectFor(session, AppRoutes.admin), isNull);
    });

    test('non-admin : accès direct à la route admin -> home', () {
      const session = SessionAuthenticated(UserRole.teacher);
      expect(redirectFor(session, AppRoutes.admin), AppRoutes.home);
    });
  });
}
