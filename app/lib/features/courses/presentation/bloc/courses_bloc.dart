import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/bloc/transformers.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/widgets/state_view.dart';

import '../../domain/course_cache.dart';
import '../../domain/entities/course.dart';
import '../../domain/repositories/course_repository.dart';

sealed class CoursesEvent extends Equatable {
  const CoursesEvent();

  @override
  List<Object?> get props => [];
}

final class CoursesStarted extends CoursesEvent {
  const CoursesStarted();
}

final class CoursesRefreshed extends CoursesEvent {
  const CoursesRefreshed();
}

final class CoursesSearchChanged extends CoursesEvent {
  const CoursesSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class CoursesNextPageRequested extends CoursesEvent {
  const CoursesNextPageRequested();
}

class CoursesState extends Equatable {
  const CoursesState({
    this.status = ViewStatus.loading,
    this.courses = const [],
    this.query = '',
    this.page = 1,
    this.hasMore = false,
    this.loadingMore = false,
    this.stale = false,
    this.failure,
  });

  final ViewStatus status;
  final List<Course> courses;
  final String query;
  final int page;
  final bool hasMore;
  final bool loadingMore;

  /// Vrai tant que la liste affichée vient du cache (réseau pas encore arrivé,
  /// ou échec : `failure` non nul = hors ligne).
  final bool stale;
  final Failure? failure;

  CoursesState copyWith({
    ViewStatus? status,
    List<Course>? courses,
    String? query,
    int? page,
    bool? hasMore,
    bool? loadingMore,
    bool? stale,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return CoursesState(
      status: status ?? this.status,
      courses: courses ?? this.courses,
      query: query ?? this.query,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      stale: stale ?? this.stale,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props =>
      [status, courses, query, page, hasMore, loadingMore, stale, failure];
}

/// Liste paginée des cours de l'utilisateur (même schéma que QuizzesBloc :
/// recherche debouncée + restartable, page suivante droppable).
class CoursesBloc extends Bloc<CoursesEvent, CoursesState> {
  CoursesBloc(this._repository, {CourseCache? cache})
      : _cache = cache,
        super(const CoursesState()) {
    on<CoursesStarted>(_onReload, transformer: restartable());
    on<CoursesRefreshed>(_onReload, transformer: restartable());
    on<CoursesSearchChanged>(
      _onSearch,
      transformer: debounceRestartable(searchDebounce),
    );
    on<CoursesNextPageRequested>(_onNextPage, transformer: droppable());
  }

  static const pageSize = 20;
  static const searchDebounce = Duration(milliseconds: 400);

  final CourseRepository _repository;
  final CourseCache? _cache;

  Future<void> _onReload(CoursesEvent event, Emitter<CoursesState> emit) =>
      _fetchFirstPage(emit, query: state.query);

  Future<void> _onSearch(
    CoursesSearchChanged event,
    Emitter<CoursesState> emit,
  ) =>
      _fetchFirstPage(emit, query: event.query);

  /// Cache puis réseau : sans filtre, le dernier état connu s'affiche tout de
  /// suite, puis le réseau le remplace. Si le réseau échoue, la liste en cache
  /// reste visible (marquée hors ligne) au lieu d'un écran d'erreur.
  Future<void> _fetchFirstPage(
    Emitter<CoursesState> emit, {
    required String query,
  }) async {
    final cached = query.isEmpty ? _cache?.read() : null;
    if (cached != null && cached.isNotEmpty) {
      emit(state.copyWith(
        status: ViewStatus.content,
        courses: cached,
        query: query,
        stale: true,
        hasMore: false,
        clearFailure: true,
      ),);
    } else {
      emit(state.copyWith(
        status: ViewStatus.loading,
        query: query,
        stale: false,
        clearFailure: true,
      ),);
    }

    final result = await _repository.listCourses(
      page: 1,
      limit: pageSize,
      query: query.isEmpty ? null : query,
    );

    switch (result) {
      case Ok(:final value):
        if (query.isEmpty) _cache?.write(value.items);
        emit(state.copyWith(
          status: value.items.isEmpty ? ViewStatus.empty : ViewStatus.content,
          courses: value.items,
          page: value.page,
          hasMore: value.hasMore,
          loadingMore: false,
          stale: false,
          clearFailure: true,
        ),);
      case Err(:final failure):
        if (state.stale && state.status == ViewStatus.content) {
          emit(state.copyWith(failure: failure)); // hors ligne, cache conservé
        } else {
          emit(state.copyWith(status: ViewStatus.error, failure: failure));
        }
    }
  }

  Future<void> _onNextPage(
    CoursesNextPageRequested event,
    Emitter<CoursesState> emit,
  ) async {
    if (!state.hasMore ||
        state.loadingMore ||
        state.status != ViewStatus.content) {
      return;
    }
    emit(state.copyWith(loadingMore: true));

    final result = await _repository.listCourses(
      page: state.page + 1,
      limit: pageSize,
      query: state.query.isEmpty ? null : state.query,
    );

    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(
          courses: [...state.courses, ...value.items],
          page: value.page,
          hasMore: value.hasMore,
          loadingMore: false,
        ),);
      case Err():
        emit(state.copyWith(loadingMore: false));
    }
  }
}
