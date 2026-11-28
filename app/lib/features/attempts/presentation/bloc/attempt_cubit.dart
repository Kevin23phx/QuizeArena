import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';

import '../../domain/entities/attempt.dart';
import '../../domain/repositories/attempt_repository.dart';

enum AttemptPhase { loading, error, answering, submitting, done }

class AttemptState extends Equatable {
  const AttemptState({
    this.phase = AttemptPhase.loading,
    this.attempt,
    this.answers = const {},
    this.index = 0,
    this.remaining = Duration.zero,
    this.failure,
    this.submitFailure,
    this.result,
  });

  final AttemptPhase phase;
  final ActiveAttempt? attempt;

  /// questionId -> index du choix.
  final Map<String, int> answers;
  final int index;

  /// Temps restant INDICATIF (horloge du serveur corrigée du décalage).
  final Duration remaining;
  final Failure? failure;
  final Failure? submitFailure;
  final AttemptResult? result;

  /// Le démarrage a échoué parce que la tentative est déjà soumise (409).
  bool get alreadySubmitted => failure is ConflictFailure;

  int get total => attempt?.questions.length ?? 0;
  int get answeredCount => answers.length;
  int get unansweredCount => total - answeredCount;
  bool get isFirst => index == 0;
  bool get isLast => total > 0 && index == total - 1;

  AttemptQuestion? get current =>
      attempt == null || total == 0 ? null : attempt!.questions[index];

  AttemptState copyWith({
    AttemptPhase? phase,
    ActiveAttempt? attempt,
    Map<String, int>? answers,
    int? index,
    Duration? remaining,
    Failure? failure,
    Failure? submitFailure,
    bool clearSubmitFailure = false,
    AttemptResult? result,
  }) {
    return AttemptState(
      phase: phase ?? this.phase,
      attempt: attempt ?? this.attempt,
      answers: answers ?? this.answers,
      index: index ?? this.index,
      remaining: remaining ?? this.remaining,
      failure: failure ?? this.failure,
      submitFailure:
          clearSubmitFailure ? null : (submitFailure ?? this.submitFailure),
      result: result ?? this.result,
    );
  }

  @override
  List<Object?> get props => [
        phase,
        attempt,
        answers,
        index,
        remaining,
        failure,
        submitFailure,
        result,
      ];
}

/// Passation d'un quiz.
///
/// Le minuteur est NON autoritaire : il part de `expiresAt - serverNow` (donc
/// indépendant de l'horloge du téléphone) et ne sert qu'à l'affichage et à
/// déclencher une soumission automatique. Le serveur décide de la clôture et
/// de la note ; une réponse hors délai n'est pas comptée.
class AttemptCubit extends Cubit<AttemptState> {
  AttemptCubit(
    this._repository,
    this.quizId, {
    DateTime Function()? now,
    bool autoTick = true,
  })  : _now = now ?? DateTime.now,
        _autoTick = autoTick,
        super(const AttemptState());

  final AttemptRepository _repository;
  final String quizId;
  final DateTime Function() _now;
  final bool _autoTick;

  Timer? _timer;
  Duration _clockOffset = Duration.zero;
  bool _autoSubmitted = false;

  Future<void> start() async {
    emit(const AttemptState());
    final result = await _repository.startAttempt(quizId);
    switch (result) {
      case Ok(:final value):
        // décalage = heure serveur - heure locale, mesuré à la réception
        _clockOffset = value.serverNow.difference(_now());
        _autoSubmitted = false;
        emit(AttemptState(
          phase: AttemptPhase.answering,
          attempt: value,
          answers: Map<String, int>.of(value.savedAnswers),
          remaining: _remainingOf(value),
        ),);
        if (_autoTick) {
          _timer?.cancel();
          _timer = Timer.periodic(const Duration(seconds: 1), (_) => onTick());
        }
      case Err(:final failure):
        emit(AttemptState(phase: AttemptPhase.error, failure: failure));
    }
  }

  Duration _remainingOf(ActiveAttempt attempt) {
    final serverTime = _now().add(_clockOffset);
    final left = attempt.expiresAt.difference(serverTime);
    return left.isNegative ? Duration.zero : left;
  }

  /// Un tick par seconde ; public pour être testé sans attendre.
  void onTick() {
    final attempt = state.attempt;
    if (attempt == null || state.phase != AttemptPhase.answering) return;
    final left = _remainingOf(attempt);
    emit(state.copyWith(remaining: left));
    if (left == Duration.zero && !_autoSubmitted) {
      _autoSubmitted = true;
      unawaited(submit());
    }
  }

  void select(int choiceIndex) {
    final question = state.current;
    final attempt = state.attempt;
    if (question == null ||
        attempt == null ||
        state.phase != AttemptPhase.answering) {
      return;
    }
    emit(state.copyWith(
      answers: {...state.answers, question.id: choiceIndex},
      clearSubmitFailure: true,
    ),);
    // Sauvegarde au fil de l'eau : en cas de coupure, la reprise les retrouve.
    // Un échec ici n'est pas bloquant : tout est renvoyé à la soumission.
    unawaited(_repository.saveAnswer(
      attemptId: attempt.id,
      questionId: question.id,
      choiceIndex: choiceIndex,
    ),);
  }

  void next() {
    if (state.phase == AttemptPhase.answering && !state.isLast) {
      emit(state.copyWith(index: state.index + 1));
    }
  }

  void previous() {
    if (state.phase == AttemptPhase.answering && !state.isFirst) {
      emit(state.copyWith(index: state.index - 1));
    }
  }

  void goTo(int index) {
    if (state.phase == AttemptPhase.answering &&
        index >= 0 &&
        index < state.total) {
      emit(state.copyWith(index: index));
    }
  }

  /// Soumission. En cas d'échec (réseau...), on reste en saisie pour réessayer :
  /// la soumission est idempotente côté serveur.
  Future<void> submit() async {
    final attempt = state.attempt;
    if (attempt == null || state.phase == AttemptPhase.submitting) return;
    emit(state.copyWith(
      phase: AttemptPhase.submitting,
      clearSubmitFailure: true,
    ),);
    final result = await _repository.submitAttempt(
      attemptId: attempt.id,
      answers: state.answers,
    );
    switch (result) {
      case Ok(:final value):
        _timer?.cancel();
        emit(state.copyWith(phase: AttemptPhase.done, result: value));
      case Err(:final failure):
        emit(state.copyWith(
          phase: AttemptPhase.answering,
          submitFailure: failure,
        ),);
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
