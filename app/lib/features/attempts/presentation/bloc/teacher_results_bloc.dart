import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/bloc/transformers.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/widgets/state_view.dart';

import '../../domain/entities/quiz_results.dart';
import '../../domain/repositories/quiz_results_repository.dart';

sealed class TeacherResultsEvent extends Equatable {
  const TeacherResultsEvent();

  @override
  List<Object?> get props => [];
}

final class TeacherResultsStarted extends TeacherResultsEvent {
  const TeacherResultsStarted();
}

final class TeacherResultsRefreshed extends TeacherResultsEvent {
  const TeacherResultsRefreshed();
}

final class TeacherResultsFilterChanged extends TeacherResultsEvent {
  const TeacherResultsFilterChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class TeacherResultsNextPageRequested extends TeacherResultsEvent {
  const TeacherResultsNextPageRequested();
}

class TeacherResultsState extends Equatable {
  const TeacherResultsState({
    this.status = ViewStatus.loading,
    this.summary,
    this.students = const [],
    this.query = '',
    this.page = 1,
    this.hasMore = false,
    this.loadingMore = false,
    this.failure,
  });

  final ViewStatus status;
  final QuizResultsSummary? summary;
  final List<StudentScore> students;
  final String query;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final Failure? failure;

  TeacherResultsState copyWith({
    ViewStatus? status,
    QuizResultsSummary? summary,
    List<StudentScore>? students,
    String? query,
    int? page,
    bool? hasMore,
    bool? loadingMore,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return TeacherResultsState(
      status: status ?? this.status,
      summary: summary ?? this.summary,
      students: students ?? this.students,
      query: query ?? this.query,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props =>
      [status, summary, students, query, page, hasMore, loadingMore, failure];
}

/// Résultats d'un quiz par étudiant (synthèse + liste filtrable paginée).
/// Transformers : filtre debouncé + restartable, page suivante droppable.
class TeacherResultsBloc
    extends Bloc<TeacherResultsEvent, TeacherResultsState> {
  TeacherResultsBloc(this._repository, {required this.quizId})
      : super(const TeacherResultsState()) {
    on<TeacherResultsStarted>(_onReload, transformer: restartable());
    on<TeacherResultsRefreshed>(_onReload, transformer: restartable());
    on<TeacherResultsFilterChanged>(
      _onFilter,
      transformer: debounceRestartable(filterDebounce),
    );
    on<TeacherResultsNextPageRequested>(_onNextPage, transformer: droppable());
  }

  static const pageSize = 20;
  static const filterDebounce = Duration(milliseconds: 400);

  final QuizResultsRepository _repository;
  final String quizId;

  Future<void> _onReload(
    TeacherResultsEvent event,
    Emitter<TeacherResultsState> emit,
  ) =>
      _loadAll(emit, query: state.query);

  Future<void> _onFilter(
    TeacherResultsFilterChanged event,
    Emitter<TeacherResultsState> emit,
  ) async {
    // On garde la synthèse affichée : seule la liste se recharge.
    emit(state.copyWith(
      status: ViewStatus.loading,
      query: event.query,
      clearFailure: true,
    ),);
    await _loadList(emit, query: event.query);
  }

  Future<void> _loadAll(
    Emitter<TeacherResultsState> emit, {
    required String query,
  }) async {
    emit(state.copyWith(
      status: ViewStatus.loading,
      query: query,
      clearFailure: true,
    ),);
    final summary = await _repository.getSummary(quizId);
    switch (summary) {
      case Err(:final failure):
        emit(state.copyWith(status: ViewStatus.error, failure: failure));
        return;
      case Ok(:final value):
        emit(state.copyWith(summary: value));
    }
    await _loadList(emit, query: query);
  }

  Future<void> _loadList(
    Emitter<TeacherResultsState> emit, {
    required String query,
  }) async {
    final result = await _repository.listStudents(
      quizId: quizId,
      page: 1,
      limit: pageSize,
      query: query.isEmpty ? null : query,
    );
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(
          status: value.items.isEmpty ? ViewStatus.empty : ViewStatus.content,
          students: value.items,
          page: value.page,
          hasMore: value.hasMore,
          loadingMore: false,
        ),);
      case Err(:final failure):
        emit(state.copyWith(status: ViewStatus.error, failure: failure));
    }
  }

  Future<void> _onNextPage(
    TeacherResultsNextPageRequested event,
    Emitter<TeacherResultsState> emit,
  ) async {
    if (!state.hasMore ||
        state.loadingMore ||
        state.status != ViewStatus.content) {
      return;
    }
    emit(state.copyWith(loadingMore: true));
    final result = await _repository.listStudents(
      quizId: quizId,
      page: state.page + 1,
      limit: pageSize,
      query: state.query.isEmpty ? null : state.query,
    );
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(
          students: [...state.students, ...value.items],
          page: value.page,
          hasMore: value.hasMore,
          loadingMore: false,
        ),);
      case Err():
        emit(state.copyWith(loadingMore: false));
    }
  }
}
