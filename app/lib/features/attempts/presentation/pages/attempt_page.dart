import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/widgets/state_view.dart';
import '../../domain/entities/attempt.dart';
import '../cubit/attempt_cubit.dart';

class AttemptPage extends StatelessWidget {
  const AttemptPage({super.key, required this.attemptId});
  final String attemptId;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => sl<AttemptCubit>(param1: attemptId)..load(),
        child: Scaffold(
          appBar: AppBar(title: const Text('Passation du quiz')),
          body: BlocBuilder<AttemptCubit, AttemptState>(
            builder: (context, state) {
              if (state.attempt == null) {
                return StateView(
                  status: state.failure == null
                      ? ViewStatus.loading
                      : ViewStatus.error,
                  failure: state.failure,
                  onRetry: () => context.read<AttemptCubit>().load(),
                  contentBuilder: (_) => const SizedBox.shrink(),
                );
              }
              final attempt = state.attempt!;
              if (attempt.isCompleted) return _Result(attempt: attempt);
              final question = attempt.currentQuestion!;
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Question ${question.position + 1} / ${question.totalQuestions}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: state.secondsRemaining /
                        (attempt.timePerQuestionSeconds ?? 1),
                  ),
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
                  for (var i = 0; i < question.options.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: OutlinedButton(
                        onPressed: state.loading
                            ? null
                            : () => context.read<AttemptCubit>().submit(i),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(question.options[i]),
                        ),
                      ),
                    ),
                  if (state.failure != null)
                    Text(
                      state.failure!.message,
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  if (state.loading)
                    const Center(child: CircularProgressIndicator()),
                ],
              );
            },
          ),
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
          for (final answer in attempt.answers)
            ListTile(
              leading: Icon(
                answer.isCorrect ? Icons.check_circle : Icons.cancel,
                color: answer.isCorrect ? Colors.green : Colors.red,
              ),
              title: Text(
                answer.wasSkipped
                    ? 'Temps écoulé'
                    : answer.isCorrect
                        ? 'Bonne réponse'
                        : 'Réponse incorrecte',
              ),
              subtitle: Text('${answer.pointsEarned} point(s)'),
            ),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            child: const Text('Terminer'),
          ),
        ],
      );
}
