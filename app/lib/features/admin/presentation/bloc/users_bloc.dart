import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/bloc/transformers.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/storage/token_storage.dart';
import 'package:quizarena/core/widgets/state_view.dart';

import '../../domain/entities/admin_entities.dart';
import '../../domain/repositories/admin_repository.dart';

sealed class UsersEvent extends Equatable {
  const UsersEvent();

  @override
  List<Object?> get props => [];
}

final class UsersStarted extends UsersEvent {
  const UsersStarted();
}

final class UsersRefreshed extends UsersEvent {
  const UsersRefreshed();
}

final class UsersSearchChanged extends UsersEvent {
  const UsersSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class UsersNextPageRequested extends UsersEvent {
  const UsersNextPageRequested();
}

/// Changement de rôle OPTIMISTE avec rollback si le serveur refuse.
final class UserRoleChangeRequested extends UsersEvent {
  const UserRoleChangeRequested(this.userId, this.role);

  final String userId;
  final UserRole role;

  @override
  List<Object?> get props => [userId, role];
}

class UsersState extends Equatable {
  const UsersState({
    this.status = ViewStatus.loading,
    this.users = const [],
    this.query = '',
    this.page = 1,
    this.hasMore = false,
    this.loadingMore = false,
    this.failure,
    this.notice,
    this.noticeId = 0,
  });

  final ViewStatus status;
  final List<AdminUser> users;
  final String query;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final Failure? failure;
  final String? notice;
  final int noticeId;

  UsersState copyWith({
    ViewStatus? status,
    List<AdminUser>? users,
    String? query,
    int? page,
    bool? hasMore,
    bool? loadingMore,
    Failure? failure,
    bool clearFailure = false,
    String? notice,
  }) {
    return UsersState(
      status: status ?? this.status,
      users: users ?? this.users,
      query: query ?? this.query,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      failure: clearFailure ? null : (failure ?? this.failure),
      notice: notice ?? this.notice,
      noticeId: notice == null ? noticeId : noticeId + 1,
    );
  }

  @override
  List<Object?> get props => [
        status,
        users,
        query,
        page,
        hasMore,
        loadingMore,
        failure,
        notice,
        noticeId,
      ];
}

/// Comptes (recherche, pagination) et changement de rôle par l'administrateur.
class UsersBloc extends Bloc<UsersEvent, UsersState> {
  UsersBloc(this._repository) : super(const UsersState()) {
    on<UsersStarted>(_onReload, transformer: restartable());
    on<UsersRefreshed>(_onReload, transformer: restartable());
    on<UsersSearchChanged>(
      _onSearch,
      transformer: debounceRestartable(searchDebounce),
    );
    on<UsersNextPageRequested>(_onNextPage, transformer: droppable());
    on<UserRoleChangeRequested>(_onRoleChange);
  }

  static const pageSize = 20;
  static const searchDebounce = Duration(milliseconds: 400);

  final AdminRepository _repository;

  Future<void> _onReload(UsersEvent event, Emitter<UsersState> emit) =>
      _fetchFirstPage(emit, query: state.query);

  Future<void> _onSearch(UsersSearchChanged event, Emitter<UsersState> emit) =>
      _fetchFirstPage(emit, query: event.query);

  Future<void> _fetchFirstPage(
    Emitter<UsersState> emit, {
    required String query,
  }) async {
    emit(state.copyWith(
      status: ViewStatus.loading,
      query: query,
      clearFailure: true,
    ));
    final result = await _repository.listUsers(
      page: 1,
      limit: pageSize,
      query: query.isEmpty ? null : query,
    );
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(
          status: value.items.isEmpty ? ViewStatus.empty : ViewStatus.content,
          users: value.items,
          page: value.page,
          hasMore: value.hasMore,
          loadingMore: false,
        ));
      case Err(:final failure):
        emit(state.copyWith(status: ViewStatus.error, failure: failure));
    }
  }

  Future<void> _onNextPage(
    UsersNextPageRequested event,
    Emitter<UsersState> emit,
  ) async {
    if (!state.hasMore ||
        state.loadingMore ||
        state.status != ViewStatus.content) {
      return;
    }
    emit(state.copyWith(loadingMore: true));
    final result = await _repository.listUsers(
      page: state.page + 1,
      limit: pageSize,
      query: state.query.isEmpty ? null : state.query,
    );
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(
          users: [...state.users, ...value.items],
          page: value.page,
          hasMore: value.hasMore,
          loadingMore: false,
        ));
      case Err():
        emit(state.copyWith(loadingMore: false));
    }
  }

  List<AdminUser> _replace(AdminUser updated) => [
        for (final u in state.users) u.id == updated.id ? updated : u,
      ];

  Future<void> _onRoleChange(
    UserRoleChangeRequested event,
    Emitter<UsersState> emit,
  ) async {
    final index = state.users.indexWhere((u) => u.id == event.userId);
    if (index < 0) return;
    final original = state.users[index];
    if (!original.canChangeRole || original.role == event.role) return;

    // 1. optimiste : le nouveau rôle s'affiche tout de suite
    emit(state.copyWith(users: _replace(original.withRole(event.role))));

    // 2. confirmation serveur
    final result = await _repository.setRole(event.userId, event.role);

    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(
          users: _replace(value),
          notice: '${value.name} : ${_label(value.role)}.',
        ));
      case Err(:final failure):
        // 3. rollback
        emit(state.copyWith(
          users: _replace(original),
          notice: 'Changement impossible : ${failure.message} '
              'Le rôle précédent a été rétabli.',
        ));
    }
  }

  String _label(UserRole role) => switch (role) {
        UserRole.teacher => 'enseignant',
        UserRole.student => 'étudiant',
        UserRole.admin => 'administrateur',
      };
}
