import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/role_request_status.dart';
import 'package:quizarena/core/session/session_cubit.dart';
import 'package:quizarena/core/storage/token_storage.dart';
import 'package:quizarena/core/widgets/state_view.dart';

import '../../domain/entities/account.dart';
import '../../domain/repositories/account_repository.dart';

class AccountState extends Equatable {
  const AccountState({
    this.status = ViewStatus.loading,
    this.account,
    this.requesting = false,
    this.failure,
    this.notice,
    this.noticeId = 0,
  });

  final ViewStatus status;
  final Account? account;
  final bool requesting;
  final Failure? failure;

  /// Message ponctuel pour l'utilisateur (snackbar) ; `noticeId` change à
  /// chaque nouveau message pour que l'UI le détecte.
  final String? notice;
  final int noticeId;

  AccountState copyWith({
    ViewStatus? status,
    Account? account,
    bool? requesting,
    Failure? failure,
    bool clearFailure = false,
    String? notice,
  }) {
    return AccountState(
      status: status ?? this.status,
      account: account ?? this.account,
      requesting: requesting ?? this.requesting,
      failure: clearFailure ? null : (failure ?? this.failure),
      notice: notice ?? this.notice,
      noticeId: notice == null ? noticeId : noticeId + 1,
    );
  }

  @override
  List<Object?> get props =>
      [status, account, requesting, failure, notice, noticeId];
}

/// Profil de l'utilisateur et demande de passage enseignant.
///
/// Le rôle fait foi côté serveur : à chaque lecture, si le rôle a changé (par
/// exemple demande acceptée par un administrateur), la session est alignée et
/// l'accueil bascule sur le bon espace sans reconnexion.
class AccountCubit extends Cubit<AccountState> {
  AccountCubit(this._repository, this._session) : super(const AccountState());

  final AccountRepository _repository;
  final SessionCubit _session;

  Future<void> load() async {
    // On garde le contenu affiché pendant un rafraîchissement.
    if (state.account == null) emit(const AccountState());
    final result = await _repository.getMe();
    switch (result) {
      case Ok(:final value):
        final previous = state.account;
        emit(state.copyWith(
          status: ViewStatus.content,
          account: value,
          clearFailure: true,
          notice: _noticeFor(previous, value),
        ));
        await _session.roleChanged(value.role);
      case Err(:final failure):
        if (state.account == null) {
          emit(AccountState(status: ViewStatus.error, failure: failure));
        } else {
          emit(state.copyWith(failure: failure));
        }
    }
  }

  String? _noticeFor(Account? previous, Account now) {
    if (previous == null) return null;
    if (previous.role != now.role && now.role == UserRole.teacher) {
      return 'Votre demande a été acceptée : vous êtes maintenant enseignant.';
    }
    final before = previous.roleRequest?.status;
    final after = now.roleRequest?.status;
    if (before == RoleRequestStatus.pending &&
        after == RoleRequestStatus.rejected) {
      return 'Votre demande n\'a pas été acceptée.';
    }
    return null;
  }

  Future<void> requestTeacher() async {
    final account = state.account;
    if (account == null || state.requesting || !account.canRequestTeacher) {
      return;
    }
    emit(state.copyWith(requesting: true, clearFailure: true));
    final result = await _repository.requestTeacherRole();
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(
          requesting: false,
          account: Account(
            id: account.id,
            name: account.name,
            email: account.email,
            role: account.role,
            roleRequest: value,
          ),
          notice: 'Demande envoyée. Un administrateur va l\'examiner.',
        ));
      case Err(:final failure):
        emit(state.copyWith(
          requesting: false,
          failure: failure,
          notice: failure.message,
        ));
        // Ex. 409 : une demande existe déjà ; on se réaligne sur le serveur.
        if (failure is ConflictFailure) await load();
    }
  }
}
