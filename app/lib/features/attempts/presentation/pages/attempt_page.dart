import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/format.dart';
import 'package:quizarena/core/router/navigation.dart';
import 'package:quizarena/core/theme/app_theme.dart';
import 'package:quizarena/core/widgets/app_card.dart';
import 'package:quizarena/core/widgets/app_header.dart';
import 'package:quizarena/features/quizzes/presentation/quiz_paths.dart';

import '../bloc/attempt_cubit.dart';

/// Passation chronométrée. Le minuteur est indicatif : le serveur décide.
class AttemptPage extends StatelessWidget {
  const AttemptPage({super.key, required this.quizId});

  final String quizId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AttemptCubit>(
      create: (_) => sl<AttemptCubit>(param1: quizId)..start(),
      child: _View(quizId: quizId),
    );
  }
}

class _View extends StatelessWidget {
  const _View({required this.quizId});

  final String quizId;

  Future<void> _confirmLeave(BuildContext context) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quitter le quiz ?'),
        content: const Text(
          'Le minuteur continue côté serveur. Vos réponses déjà choisies sont '
          'conservées et vous pourrez reprendre tant que le temps n\'est pas écoulé.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Rester'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Quitter'),
          ),
        ],
      ),
    );
    if (leave == true && context.mounted) goBack(context);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AttemptCubit, AttemptState>(
      listenWhen: (p, c) =>
          (p.phase != c.phase && c.phase == AttemptPhase.done) ||
          (p.submitFailure != c.submitFailure && c.submitFailure != null),
      listener: (context, state) {
        if (state.phase == AttemptPhase.done) {
          context.pushReplacement(QuizPaths.result(quizId));
        } else if (state.submitFailure != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.submitFailure!.message)),
          );
        }
      },
      builder: (context, state) {
        final inProgress = state.phase == AttemptPhase.answering ||
            state.phase == AttemptPhase.submitting;
        return PopScope(
          canPop: !inProgress,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _confirmLeave(context);
          },
          child: Scaffold(body: _body(context, state)),
        );
      },
    );
  }

  Widget _body(BuildContext context, AttemptState state) {
    switch (state.phase) {
      case AttemptPhase.loading:
        return const Center(child: CircularProgressIndicator());
      case AttemptPhase.error:
        return Column(
          children: [
            AppHeader(title: 'Quiz', onBack: () => goBack(context)),
            Expanded(child: _StartError(quizId: quizId, state: state)),
          ],
        );
      case AttemptPhase.done:
        return const Center(child: CircularProgressIndicator());
      case AttemptPhase.answering:
      case AttemptPhase.submitting:
        return _Question(state: state);
    }
  }
}

class _StartError extends StatelessWidget {
  const _StartError({required this.quizId, required this.state});

  final String quizId;
  final AttemptState state;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(
              state.failure?.message ?? 'Impossible de démarrer le quiz.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (state.alreadySubmitted)
              FilledButton(
                onPressed: () =>
                    context.pushReplacement(QuizPaths.result(quizId)),
                child: const Text('Voir mon résultat'),
              )
            else
              FilledButton.icon(
                onPressed: () => context.read<AttemptCubit>().start(),
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
          ],
        ),
      ),
    );
  }
}

class _Question extends StatelessWidget {
  const _Question({required this.state});

  final AttemptState state;

  Future<void> _confirmSubmit(BuildContext context) async {
    final cubit = context.read<AttemptCubit>();
    final missing = state.unansweredCount;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Terminer le quiz ?'),
        content: Text(
          missing == 0
              ? 'Toutes les questions ont une réponse. Une fois envoyé, vous '
                  'ne pourrez plus modifier vos réponses.'
              : '$missing question${missing > 1 ? 's' : ''} sans réponse. '
                  'Une fois envoyé, vous ne pourrez plus modifier vos réponses.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Continuer'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );
    if (ok == true) await cubit.submit();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AttemptCubit>();
    final question = state.current!;
    final submitting = state.phase == AttemptPhase.submitting;
    final selected = state.answers[question.id];
    final urgent = state.remaining.inSeconds <= 60;
    final timeUp = state.remaining == Duration.zero;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
            20,
            MediaQuery.paddingOf(context).top + 12,
            20,
            20,
          ),
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question ${state.index + 1} / ${state.total}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Semantics(
                    label: 'Temps restant',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4,),
                      decoration: BoxDecoration(
                        color: urgent ? AppColors.accent : Colors.white24,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.timer_outlined,
                              size: 16,
                              color: urgent ? AppColors.ink : Colors.white,),
                          const SizedBox(width: 4),
                          Text(
                            formatClock(state.remaining),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: urgent ? AppColors.ink : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  minHeight: 8,
                  value: (state.index + 1) / state.total,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation(AppColors.accent),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Text(
                  question.text,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < question.choices.length; i++) ...[
                _Choice(
                  letter: String.fromCharCode(65 + i),
                  label: question.choices[i],
                  selected: selected == i,
                  enabled: !submitting && !timeUp,
                  onTap: () => cubit.select(i),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 6),
              Text(
                timeUp
                    ? 'Temps écoulé : envoi de vos réponses…'
                    : 'Le minuteur est indicatif : le serveur décide de la clôture.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
        if (state.submitFailure != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: AppCard(
              color: const Color(0xFFFBE9E7),
              child: Row(
                children: [
                  const Icon(Icons.wifi_off, color: AppColors.error),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('Envoi impossible. Vos réponses sont gardées.'),
                  ),
                  TextButton(
                    onPressed: submitting ? null : cubit.submit,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        submitting || state.isFirst ? null : cubit.previous,
                    child: const Text('Précédent'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: submitting
                        ? null
                        : state.isLast
                            ? () => _confirmSubmit(context)
                            : cubit.next,
                    child: submitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : Text(state.isLast ? 'Terminer' : 'Suivant'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.letter,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String letter;
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primarySoft : Colors.white,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: enabled ? onTap : null,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
                width: selected ? 2 : 1.5,
              ),
            ),
            child: Row(
              children: [
                Text(
                  '$letter ·',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle, color: AppColors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
