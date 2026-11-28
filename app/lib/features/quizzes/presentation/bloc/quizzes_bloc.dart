import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/bloc/transformers.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/widgets/state_view.dart';

import '../../domain/entities/quiz.dart';
import '../../domain/repositories/quiz_repository.dart';

// --- Événements ---

sealed class QuizzesEvent extends Equatable {
  const QuizzesEvent();

  @override
  List<Object?> get props => [];
}

/// Premier chargement de l'écran.
final class QuizzesStarted extends QuizzesEvent {
  const QuizzesStarted();
}

/// Rechargement explicite.
final class QuizzesRefreshed extends QuizzesEvent {
  const QuizzesRefreshed();
}

final class QuizzesSearchChanged extends QuizzesEvent {
  const QuizzesSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class QuizzesNextPageRequested extends QuizzesEvent {
  const QuizzesNextPageRequested();
}

/// Suppression optimiste d'un quiz.
final class QuizDeleteRequested extends QuizzesEvent {
  const QuizDeleteRequested(this.quizId);

  final String quizId;

  @override
  List<Object?> get props => [quizId];
}

// --- État ---

class QuizzesState extends Equatable {
  const QuizzesState({
    this.status = ViewStatus.loading,
    this.quizzes = const [],
    this.query = '',
    this.page = 1,
    this.hasMore = false,
    this.loadingMore = false,
    this.failure,
    this.actionFailure,
    this.actionId = 0,
  });

  final ViewStatus status;
  final List<Quiz> quizzes;
  final String query;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final Failure? failure;

  /// Erreur liée à une action comme la suppression.
  final Failure? actionFailure;

  /// Identifiant incrémenté à chaque échec d'action.
  final int actionId;

  QuizzesState copyWith({
    ViewStatus? status,
    List<Quiz>? quizzes,
    String? query,
    int? page,
    bool? hasMore,
    bool? loadingMore,
    Failure? failure,
    bool clearFailure = false,
    Failure? actionFailure,
    int? actionId,
  }) {
    return QuizzesState(
      status: status ?? this.status,
      quizzes: quizzes ?? this.quizzes,
      query: query ?? this.query,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      failure: clearFailure ? null : (failure ?? this.failure),
      actionFailure: actionFailure ?? this.actionFailure,
      actionId: actionId ?? this.actionId,
    );
  }

  @override
  List<Object?> get props => [
        status,
        quizzes,
        query,
        page,
        hasMore,
        loadingMore,
        failure,
        actionFailure,
        actionId,
      ];
}

// --- BLoC ---

/// Liste paginée des quiz d'un cours, avec recherche et suppression optimiste.
class QuizzesBloc extends Bloc<QuizzesEvent, QuizzesState> {
  QuizzesBloc(this._repository, {required this.courseId})
      : super(const QuizzesState()) {
    on<QuizzesStarted>(_onReload, transformer: restartable());
    on<QuizzesRefreshed>(_onReload, transformer: restartable());

    on<QuizzesSearchChanged>(
      _onSearch,
      transformer: debounceRestartable(searchDebounce),
    );

    on<QuizzesNextPageRequested>(
      _onNextPage,
      transformer: droppable(),
    );

    on<QuizDeleteRequested>(_onDelete);
  }

  static const pageSize = 20;
  static const searchDebounce = Duration(milliseconds: 400);

  final QuizRepository _repository;
  final String courseId;

  Future<void> _onReload(
    QuizzesEvent event,
    Emitter<QuizzesState> emit,
  ) =>
      _fetchFirstPage(emit, query: state.query);

  Future<void> _onSearch(
    QuizzesSearchChanged event,
    Emitter<QuizzesState> emit,
  ) =>
      _fetchFirstPage(emit, query: event.query);

  Future<void> _fetchFirstPage(
    Emitter<QuizzesState> emit, {
    required String query,
  }) async {
    emit(
      state.copyWith(
        status: ViewStatus.loading,
        query: query,
        clearFailure: true,
      ),
    );

    final result = await _repository.listQuizzes(
      courseId: courseId,
      page: 1,
      limit: pageSize,
      query: query.isEmpty ? null : query,
    );

    switch (result) {
      case Ok(:final value):
        emit(
          state.copyWith(
            status: value.items.isEmpty
                ? ViewStatus.empty
                : ViewStatus.content,
            quizzes: value.items,
            page: value.page,
            hasMore: value.hasMore,
            loadingMore: false,
          ),
        );

      case Err(:final failure):
        emit(
          state.copyWith(
            status: ViewStatus.error,
            failure: failure,
          ),
        );
    }
  }

  Future<void> _onNextPage(
    QuizzesNextPageRequested event,
    Emitter<QuizzesState> emit,
  ) async {
    if (!state.hasMore ||
        state.loadingMore ||
        state.status != ViewStatus.content) {
      return;
    }

    emit(state.copyWith(loadingMore: true));

    final result = await _repository.listQuizzes(
      courseId: courseId,
      page: state.page + 1,
      limit: pageSize,
      query: state.query.isEmpty ? null : state.query,
    );

    switch (result) {
      case Ok(:final value):
        emit(
          state.copyWith(
            quizzes: [...state.quizzes, ...value.items],
            page: value.page,
            hasMore: value.hasMore,
            loadingMore: false,
          ),
        );

      case Err():
        emit(state.copyWith(loadingMore: false));
    }
  }

  /// Supprime immédiatement le quiz de la liste.
  /// Si le serveur refuse la suppression, le quiz est restauré.
  Future<void> _onDelete(
    QuizDeleteRequested event,
    Emitter<QuizzesState> emit,
  ) async {
    final index = state.quizzes.indexWhere(
      (quiz) => quiz.id == event.quizId,
    );

    if (index < 0) return;

    final removedQuiz = state.quizzes[index];

    // 1. Suppression immédiate dans l'interface.
    final remaining = [...state.quizzes]..removeAt(index);

    emit(
      state.copyWith(
        quizzes: remaining,
        status: remaining.isEmpty
            ? ViewStatus.empty
            : ViewStatus.content,
      ),
    );

    // 2. Demande de suppression au dépôt.
    final result = await _repository.deleteQuiz(event.quizId);

    // 3. Si la suppression échoue, restauration du quiz.
    if (result is Err<void>) {
      final restored = [...state.quizzes];

      final restoreIndex = index > restored.length
          ? restored.length
          : index;

      restored.insert(restoreIndex, removedQuiz);

      emit(
        state.copyWith(
          quizzes: restored,
          status: ViewStatus.content,
          actionFailure: result.failure,
          actionId: state.actionId + 1,
        ),
      );
    }
  }
}
