import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/session/session_cubit.dart';

import '../../domain/repositories/auth_repository.dart';

enum AuthMode { login, register }

enum AuthStatus { idle, submitting, success, failure }

class AuthFormState extends Equatable {
  const AuthFormState({
    this.mode = AuthMode.login,
    this.status = AuthStatus.idle,
    this.failure,
  });

  final AuthMode mode;
  final AuthStatus status;
  final Failure? failure;

  String? fieldError(String field) {
    final f = failure;
    return f is ValidationFailure ? f.fieldErrors[field] : null;
  }

  /// Erreur non liée à un champ (identifiants invalides, réseau, serveur).
  String? get generalError {
    final f = failure;
    if (f == null || f is ValidationFailure) return null;
    return f.message;
  }

  @override
  List<Object?> get props => [mode, status, failure];
}

/// Connexion et inscription. La validation locale est un confort ; le serveur
/// revalide toujours (422 par champ).
class AuthCubit extends Cubit<AuthFormState> {
  AuthCubit(this._repository, this._session) : super(const AuthFormState());

  final AuthRepository _repository;
  final SessionCubit _session;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static const minPasswordLength = 8;

  void setMode(AuthMode mode) => emit(AuthFormState(mode: mode));

  Map<String, String> validate({
    required String name,
    required String email,
    required String password,
  }) {
    final errors = <String, String>{};
    if (state.mode == AuthMode.register && name.trim().isEmpty) {
      errors['name'] = 'Le nom est requis.';
    }
    if (!_emailPattern.hasMatch(email.trim())) {
      errors['email'] = 'Adresse e-mail invalide.';
    }
    if (password.length < minPasswordLength) {
      errors['password'] = '$minPasswordLength caractères minimum';
    }
    return errors;
  }

  Future<void> submit({
    String name = '',
    required String email,
    required String password,
  }) async {
    if (state.status == AuthStatus.submitting) return;
    final errors = validate(name: name, email: email, password: password);
    if (errors.isNotEmpty) {
      emit(AuthFormState(
        mode: state.mode,
        status: AuthStatus.failure,
        failure: ValidationFailure(fieldErrors: errors),
      ),);
      return;
    }

    final mode = state.mode;
    emit(AuthFormState(mode: mode, status: AuthStatus.submitting));
    final result = mode == AuthMode.login
        ? await _repository.login(email: email.trim(), password: password)
        : await _repository.register(
            name: name.trim(),
            email: email.trim(),
            password: password,
          );

    switch (result) {
      case Ok(:final value):
        emit(AuthFormState(mode: mode, status: AuthStatus.success));
        // Le router redirige vers l'accueil dès que la session change.
        _session.signedIn(value.role);
      case Err(:final failure):
        emit(AuthFormState(
          mode: mode,
          status: AuthStatus.failure,
          failure: failure,
        ),);
    }
  }
}
