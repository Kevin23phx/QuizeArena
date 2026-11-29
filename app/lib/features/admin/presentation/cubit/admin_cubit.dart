import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';

import '../../domain/entities/admin_user.dart';
import '../../domain/entities/role_request.dart';
import '../../domain/repositories/admin_repository.dart';

enum AdminStatus { loading, error, content }

class AdminState extends Equatable {
  const AdminState({
    this.status = AdminStatus.loading,
    this.users = const [],
    this.roleRequests = const [],
    this.failure,
    this.query = '',
    this.usersPage = 1,
    this.roleRequestsPage = 1,
    this.hasMoreUsers = false,
    this.hasMoreRoleRequests = false,
    this.loadingUsers = false,
    this.loadingMoreUsers = false,
    this.loadingMoreRoleRequests = false,
    this.actionLoading = false,
  });

  final AdminStatus status;
  final List<AdminUser> users;
  final List<RoleRequest> roleRequests;
  final Failure? failure;
  final String query;
  final int usersPage;
  final int roleRequestsPage;
  final bool hasMoreUsers;
  final bool hasMoreRoleRequests;
  final bool loadingUsers;
  final bool loadingMoreUsers;
  final bool loadingMoreRoleRequests;
  final bool actionLoading;

  AdminState copyWith({
    AdminStatus? status,
    List<AdminUser>? users,
    List<RoleRequest>? roleRequests,
    Failure? failure,
    bool clearFailure = false,
    String? query,
    int? usersPage,
    int? roleRequestsPage,
    bool? hasMoreUsers,
    bool? hasMoreRoleRequests,
    bool? loadingUsers,
    bool? loadingMoreUsers,
    bool? loadingMoreRoleRequests,
    bool? actionLoading,
  }) =>
      AdminState(
        status: status ?? this.status,
        users: users ?? this.users,
        roleRequests: roleRequests ?? this.roleRequests,
        failure: clearFailure ? null : failure ?? this.failure,
        query: query ?? this.query,
        usersPage: usersPage ?? this.usersPage,
        roleRequestsPage: roleRequestsPage ?? this.roleRequestsPage,
        hasMoreUsers: hasMoreUsers ?? this.hasMoreUsers,
        hasMoreRoleRequests: hasMoreRoleRequests ?? this.hasMoreRoleRequests,
        loadingUsers: loadingUsers ?? this.loadingUsers,
        loadingMoreUsers: loadingMoreUsers ?? this.loadingMoreUsers,
        loadingMoreRoleRequests:
            loadingMoreRoleRequests ?? this.loadingMoreRoleRequests,
        actionLoading: actionLoading ?? this.actionLoading,
      );

  @override
  List<Object?> get props => [
        status,
        users,
        roleRequests,
        failure,
        query,
        usersPage,
        roleRequestsPage,
        hasMoreUsers,
        hasMoreRoleRequests,
        loadingUsers,
        loadingMoreUsers,
        loadingMoreRoleRequests,
        actionLoading,
      ];
}

class AdminCubit extends Cubit<AdminState> {
  AdminCubit(this._repository) : super(const AdminState());

  static const _pageSize = 50;
  final AdminRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(status: AdminStatus.loading, clearFailure: true));
    final usersResult = await _repository.listUsers(
      page: 1,
      limit: _pageSize,
      query: state.query,
    );
    switch (usersResult) {
      case Ok<Paginated<AdminUser>>(:final value):
        final users = value;
        final requestsResult = await _repository.listRoleRequests(
          page: 1,
          limit: _pageSize,
        );
        switch (requestsResult) {
          case Ok<Paginated<RoleRequest>>(:final value):
            emit(
              state.copyWith(
                status: AdminStatus.content,
                users: users.items,
                roleRequests: value.items,
                usersPage: 1,
                roleRequestsPage: 1,
                hasMoreUsers: users.hasMore,
                hasMoreRoleRequests: value.hasMore,
                clearFailure: true,
              ),
            );
          case Err<Paginated<RoleRequest>>(:final failure):
            emit(
              state.copyWith(status: AdminStatus.error, failure: failure),
            );
        }
      case Err<Paginated<AdminUser>>(:final failure):
        emit(state.copyWith(status: AdminStatus.error, failure: failure));
    }
  }

  void setQuery(String query) {
    emit(state.copyWith(query: query));
  }

  Future<Failure?> searchUsers(String query) async {
    final trimmed = query.trim();
    emit(
      state.copyWith(
        query: trimmed,
        loadingUsers: true,
        clearFailure: true,
      ),
    );
    final result = await _repository.listUsers(
      page: 1,
      limit: _pageSize,
      query: trimmed,
    );
    switch (result) {
      case Ok<Paginated<AdminUser>>(:final value):
        emit(
          state.copyWith(
            users: value.items,
            usersPage: 1,
            hasMoreUsers: value.hasMore,
            loadingUsers: false,
            clearFailure: true,
          ),
        );
        return null;
      case Err<Paginated<AdminUser>>(:final failure):
        emit(state.copyWith(loadingUsers: false));
        return failure;
    }
  }

  Future<Failure?> loadMoreUsers() async {
    if (!state.hasMoreUsers || state.loadingMoreUsers) return null;
    emit(state.copyWith(loadingMoreUsers: true));
    final nextPage = state.usersPage + 1;
    final result = await _repository.listUsers(
      page: nextPage,
      limit: _pageSize,
      query: state.query,
    );
    switch (result) {
      case Ok<Paginated<AdminUser>>(:final value):
        emit(
          state.copyWith(
            users: [...state.users, ...value.items],
            usersPage: nextPage,
            hasMoreUsers: value.hasMore,
            loadingMoreUsers: false,
          ),
        );
        return null;
      case Err<Paginated<AdminUser>>(:final failure):
        emit(state.copyWith(loadingMoreUsers: false));
        return failure;
    }
  }

  Future<Failure?> loadMoreRoleRequests() async {
    if (!state.hasMoreRoleRequests || state.loadingMoreRoleRequests) {
      return null;
    }
    emit(state.copyWith(loadingMoreRoleRequests: true));
    final nextPage = state.roleRequestsPage + 1;
    final result = await _repository.listRoleRequests(
      page: nextPage,
      limit: _pageSize,
    );
    switch (result) {
      case Ok<Paginated<RoleRequest>>(:final value):
        emit(
          state.copyWith(
            roleRequests: [...state.roleRequests, ...value.items],
            roleRequestsPage: nextPage,
            hasMoreRoleRequests: value.hasMore,
            loadingMoreRoleRequests: false,
          ),
        );
        return null;
      case Err<Paginated<RoleRequest>>(:final failure):
        emit(state.copyWith(loadingMoreRoleRequests: false));
        return failure;
    }
  }

  Future<Failure?> updateUserRole({
    required String userId,
    required ManagedUserRole role,
  }) async {
    emit(state.copyWith(actionLoading: true));
    final result = await _repository.updateUserRole(userId: userId, role: role);
    switch (result) {
      case Ok<AdminUser>(:final value):
        emit(
          state.copyWith(
            users: [
              for (final user in state.users)
                if (user.id == value.id) value else user,
            ],
            actionLoading: false,
          ),
        );
        return null;
      case Err<AdminUser>(:final failure):
        emit(state.copyWith(actionLoading: false));
        return failure;
    }
  }

  Future<Failure?> updateUserStatus({
    required String userId,
    required bool isActive,
  }) async {
    emit(state.copyWith(actionLoading: true));
    final result = await _repository.updateUserStatus(
      userId: userId,
      isActive: isActive,
    );
    switch (result) {
      case Ok<AdminUser>(:final value):
        emit(
          state.copyWith(
            users: [
              for (final user in state.users)
                if (user.id == value.id) value else user,
            ],
            actionLoading: false,
          ),
        );
        return null;
      case Err<AdminUser>(:final failure):
        emit(state.copyWith(actionLoading: false));
        return failure;
    }
  }

  Future<Failure?> decideRoleRequest({
    required String requestId,
    required bool approve,
  }) async {
    emit(state.copyWith(actionLoading: true));
    final result = await _repository.decideRoleRequest(
      requestId: requestId,
      approve: approve,
    );
    switch (result) {
      case Ok<void>():
        final request = state.roleRequests.firstWhere(
          (item) => item.id == requestId,
        );
        emit(
          state.copyWith(
            users: approve
                ? [
                    for (final user in state.users)
                      if (user.id == request.userId)
                        user.copyWith(role: ManagedUserRole.teacher)
                      else
                        user,
                  ]
                : state.users,
            roleRequests: [
              for (final item in state.roleRequests)
                if (item.id != requestId) item,
            ],
            actionLoading: false,
          ),
        );
        return null;
      case Err<void>(:final failure):
        emit(state.copyWith(actionLoading: false));
        return failure;
    }
  }
}
