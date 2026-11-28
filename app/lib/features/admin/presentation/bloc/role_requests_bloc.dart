import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/widgets/state_view.dart';

import '../../domain/entities/admin_entities.dart';
import '../../domain/repositories/admin_repository.dart';

sealed class RoleRequestsEvent extends Equatable {
  const RoleRequestsEvent();

  @override
  List<Object?> get props => [];
}

final class RoleRequestsStarted extends RoleRequestsEvent {
  const RoleRequestsStarted();
}

final class RoleRequestsRefreshed extends RoleRequestsEvent {
  const RoleRequestsRefreshed();
}

final class RoleRequestsNextPageRequested extends RoleRequestsEvent {
  const RoleRequestsNextPageRequested();
}

/// Décision OPTIMISTE : la demande quitte la liste tout de suite ; en cas
/// d'échec réseau/serveur elle y revient (rollback).
final class RoleRequestDecided extends RoleRequestsEvent {
  const RoleRequestDecided(this.requestId, {required this.approve});

  final String requestId;
  final bool approve;

  @override
  List<Object?> get props => [requestId, approve];
}

class RoleRequestsState extends Equatable {
  const RoleRequestsState({
    this.status = ViewStatus.loading,
    this.requests = const [],
    this.page = 1,
    this.hasMore = false,
    this.loadingMore = false,
    this.failure,
    this.notice,
    this.noticeId = 0,
  });

  final ViewStatus status;
  final List<RoleRequestItem> requests;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final Failure? failure;

  /// Message ponctuel (snackbar) ; `noticeId` change à chaque message.
  final String? notice;
  final int noticeId;

  RoleRequestsState copyWith({
    ViewStatus? status,
    List<RoleRequestItem>? requests,
    int? page,
    bool? hasMore,
    bool? loadingMore,
    Failure? failure,
    bool clearFailure = false,
    String? notice,
  }) {
    return RoleRequestsState(
      status: status ?? this.status,
      requests: requests ?? this.requests,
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
        requests,
        page,
        hasMore,
        loadingMore,
        failure,
        notice,
        noticeId,
      ];
}

/// Demandes de passage enseignant en attente (espace administrateur).
class RoleRequestsBloc extends Bloc<RoleRequestsEvent, RoleRequestsState> {
  RoleRequestsBloc(this._repository) : super(const RoleRequestsState()) {
    on<RoleRequestsStarted>(_onReload, transformer: restartable());
    on<RoleRequestsRefreshed>(_onReload, transformer: restartable());
    on<RoleRequestsNextPageRequested>(_onNextPage, transformer: droppable());
    on<RoleRequestDecided>(_onDecided); // décisions indépendantes : parallèles
  }

  static const pageSize = 20;

  final AdminRepository _repository;

  Future<void> _onReload(
    RoleRequestsEvent event,
    Emitter<RoleRequestsState> emit,
  ) async {
    emit(state.copyWith(status: ViewStatus.loading, clearFailure: true));
    final result = await _repository.listRequests(page: 1, limit: pageSize);
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(
          status: value.items.isEmpty ? ViewStatus.empty : ViewStatus.content,
          requests: value.items,
          page: value.page,
          hasMore: value.hasMore,
          loadingMore: false,
        ));
      case Err(:final failure):
        emit(state.copyWith(status: ViewStatus.error, failure: failure));
    }
  }

  Future<void> _onNextPage(
    RoleRequestsNextPageRequested event,
    Emitter<RoleRequestsState> emit,
  ) async {
    if (!state.hasMore ||
        state.loadingMore ||
        state.status != ViewStatus.content) {
      return;
    }
    emit(state.copyWith(loadingMore: true));
    final result = await _repository.listRequests(
      page: state.page + 1,
      limit: pageSize,
    );
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(
          requests: [...state.requests, ...value.items],
          page: value.page,
          hasMore: value.hasMore,
          loadingMore: false,
        ));
      case Err():
        emit(state.copyWith(loadingMore: false));
    }
  }

  Future<void> _onDecided(
    RoleRequestDecided event,
    Emitter<RoleRequestsState> emit,
  ) async {
    final index = state.requests.indexWhere((r) => r.id == event.requestId);
    if (index < 0) return;
    final item = state.requests[index];

    // 1. mise à jour optimiste
    final remaining = [...state.requests]..removeAt(index);
    emit(state.copyWith(
      requests: remaining,
      status: remaining.isEmpty ? ViewStatus.empty : ViewStatus.content,
    ));

    // 2. confirmation serveur
    final result =
        await _repository.decide(event.requestId, approve: event.approve);

    switch (result) {
      case Ok():
        emit(state.copyWith(
          notice: event.approve
              ? '${item.userName} est maintenant enseignant.'
              : 'Demande de ${item.userName} refusée.',
        ));
      case Err(:final failure):
        if (failure is ConflictFailure) {
          // Déjà traitée ailleurs : on la laisse disparaître, sans rollback.
          emit(state.copyWith(notice: failure.message));
          return;
        }
        // 3. rollback
        final restored = [...state.requests]
          ..insert(index.clamp(0, state.requests.length), item);
        emit(state.copyWith(
          requests: restored,
          status: ViewStatus.content,
          notice: 'Action impossible : ${failure.message} '
              'La demande a été remise dans la liste.',
        ));
    }
  }
}
