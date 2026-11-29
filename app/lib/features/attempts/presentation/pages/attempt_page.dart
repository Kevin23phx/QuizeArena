import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/router/routes.dart';
import 'package:quizarena/core/widgets/state_view.dart';
import '../../domain/entities/attempt.dart';
import '../cubit/attempt_cubit.dart';

class AttemptPage extends StatelessWidget {
  const AttemptPage({super.key, required this.attemptId});
  final String attemptId;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => sl<AttemptCubit>(param1: attemptId)..load(),
        child: BlocBuilder<AttemptCubit, AttemptState>(
          builder: (context, state) {
            final attempt = state.attempt;
            return Scaffold(
              appBar: AppBar(
                title: const Text('Passation du quiz'),
                leading: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(AppRoutes.home);
                    }
                  },
                ),
              ),
              body: Builder(
                builder: (context) {
                  if (attempt == null) {
                    return StateView(
                      status: state.failure == null
                          ? ViewStatus.loading
                          : ViewStatus.error,
                      failure: state.failure,
                      onRetry: () => context.read<AttemptCubit>().load(),
                      contentBuilder: (_) => const SizedBox.shrink(),
                    );
                  }
                  if (attempt.isCompleted) return _Result(attempt: attempt);
                  final question = attempt.currentQuestion;
                  if (question == null) {
                    if (attempt.answers.isNotEmpty) {
                      return _Result(attempt: attempt);
                    }
                    return const Center(child: CircularProgressIndicator());
                  }

                  final totalTime = attempt.timePerQuestionSeconds ?? 10;
                  final progress = totalTime > 0
                      ? (state.secondsRemaining / totalTime).clamp(0.0, 1.0)
                      : 0.0;

                  return ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text(
                        'Question ${question.position + 1} / ${question.totalQuestions}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(value: progress),
                      const SizedBox(height: 8),
                      Text(
                        'Temps restant : ${state.secondsRemaining} s',
                        textAlign: TextAlign.end,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        question.prompt,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 18),
                      for (var i = 0; i < question.options.length; i++) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: OutlinedButton(
                            style: state.selectedOptionIndex == i
                                ? OutlinedButton.styleFrom(
                                    side: BorderSide(
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      width: 2,
                                    ),
                                    backgroundColor: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withValues(alpha: 0.1),
                                  )
                                : null,
                            onPressed: state.loading
                                ? null
                                : () => context.read<AttemptCubit>().submit(i),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Expanded(child: Text(question.options[i])),
                                  if (state.loading &&
                                      state.selectedOptionIndex == i) ...[
                                    const SizedBox(width: 8),
                                    const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (state.failure != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          state.failure!.message,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            );
          },
        ),
      );
}

class _Result extends StatelessWidget {
  const _Result({required this.attempt});
  final Attempt attempt;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.emoji_events_outlined, size: 64),
          const SizedBox(height: 12),
          Text(
            'Résultat final',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            '${attempt.score} / ${attempt.totalPoints}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 18),
          ...attempt.answers.map((answer) {
            final selectedOptionIndex = answer.selectedOptionIndex;
            return ListTile(
              leading: Icon(
                answer.isCorrect ? Icons.check_circle : Icons.cancel,
                color: answer.isCorrect ? Colors.green : Colors.red,
              ),
              title: Text(answer.prompt),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    selectedOptionIndex == null
                        ? 'Temps écoulé — aucune réponse'
                        : 'Ta réponse : ${answer.options[selectedOptionIndex]}',
                  ),
                  Text(
                    'Bonne réponse : ${answer.options[answer.correctOptionIndex]}',
                    style: TextStyle(
                      color: Colors.green.shade800,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text('${answer.pointsEarned} point(s)'),
                ],
              ),
            );
          }),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.home);
              }
            },
            child: const Text('Terminer'),
          ),
        ],
      );
}
