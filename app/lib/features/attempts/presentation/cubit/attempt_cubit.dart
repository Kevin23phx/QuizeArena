import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import '../../domain/entities/attempt.dart';
import '../../domain/repositories/attempt_repository.dart';

class AttemptState extends Equatable {
  const AttemptState({
    this.attempt,
    this.failure,
    this.loading = true,
    this.secondsRemaining = 0,
    this.selectedOptionIndex,
  });
  final Attempt? attempt;
  final Failure? failure;
  final bool loading;
  final int secondsRemaining;
  final int? selectedOptionIndex;

  @override
  List<Object?> get props =>
      [attempt, failure, loading, secondsRemaining, selectedOptionIndex];
}

class AttemptCubit extends Cubit<AttemptState> {
  AttemptCubit(this._repository, this.attemptId) : super(const AttemptState());
  final AttemptRepository _repository;
  final String attemptId;
  Timer? _timer;

  Future<void> load() async {
    _timer?.cancel();
    emit(
      AttemptState(
        attempt: state.attempt,
        loading: true,
        secondsRemaining: state.secondsRemaining,
        selectedOptionIndex: null,
      ),
    );
    final result = await _repository.get(attemptId);
    switch (result) {
      case Ok<Attempt>(:final value):
        _setAttempt(value);
      case Err<Attempt>(:final failure):
        emit(
          AttemptState(
            attempt: state.attempt,
            loading: false,
            failure: failure,
            secondsRemaining: state.secondsRemaining,
            selectedOptionIndex: null,
          ),
        );
    }
  }

  Future<Failure?> start(String quizId) async {
    _timer?.cancel();
    emit(const AttemptState(loading: true));
    final result = await _repository.start(quizId);
    switch (result) {
      case Ok<Attempt>(:final value):
        _setAttempt(value);
        return null;
      case Err<Attempt>(:final failure):
        emit(
          AttemptState(
            loading: false,
            failure: failure,
            selectedOptionIndex: null,
          ),
        );
        return failure;
    }
  }

  Future<Failure?> submit(int selectedOptionIndex) async {
    final attempt = state.attempt;
    final question = attempt?.currentQuestion;
    if (attempt == null || question == null || state.loading) return null;

    // Arrêter immédiatement le compte à rebours pour éviter les ticks concurrents,
    // les déverrouillages prématurés et les appels load() en parallèle.
    _timer?.cancel();

    emit(
      AttemptState(
        attempt: attempt,
        loading: true,
        secondsRemaining: state.secondsRemaining,
        selectedOptionIndex: selectedOptionIndex,
      ),
    );
    final result = await _repository.submit(
      attemptId: attempt.id,
      questionId: question.id,
      selectedOptionIndex: selectedOptionIndex,
    );
    switch (result) {
      case Ok<Attempt>(:final value):
        _setAttempt(value);
        return null;
      case Err<Attempt>(:final failure):
        if (failure is ConflictFailure) {
          // L'état sur le serveur a changé (ex: expiration du temps ou question déjà passée)
          await load();
        } else {
          emit(
            AttemptState(
              attempt: attempt,
              loading: false,
              failure: failure,
              secondsRemaining: state.secondsRemaining,
              selectedOptionIndex: null,
            ),
          );
        }
        return failure;
    }
  }

  void _setAttempt(Attempt attempt) {
    _timer?.cancel();
    final duration = attempt.remainingWhenReceived?.inSeconds ?? 0;
    emit(
      AttemptState(
        attempt: attempt,
        loading: false,
        secondsRemaining: duration,
        selectedOptionIndex: null,
      ),
    );
    if (attempt.isInProgress) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        final remaining = state.secondsRemaining - 1;
        if (remaining <= 0) {
          _timer?.cancel();
          load(); // Le serveur fait avancer la tentative après expiration.
        } else {
          emit(
            AttemptState(
              attempt: attempt,
              secondsRemaining: remaining,
              loading: false,
              selectedOptionIndex: null,
            ),
          );
        }
      });
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
