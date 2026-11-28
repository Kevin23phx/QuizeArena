import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/format.dart';
import 'package:quizarena/core/router/navigation.dart';
import 'package:quizarena/core/theme/app_theme.dart';
import 'package:quizarena/core/widgets/app_card.dart';
import 'package:quizarena/core/widgets/app_header.dart';
import 'package:quizarena/core/widgets/state_view.dart';
import 'package:quizarena/core/widgets/status_chip.dart';
import 'package:quizarena/features/quizzes/presentation/quiz_paths.dart';

import '../../domain/entities/attempt.dart';
import '../bloc/result_cubit.dart';

/// Résultat personnel. Note et bonnes réponses viennent du serveur ;
/// les bonnes réponses n'existent côté app qu'après soumission.
class ResultPage extends StatelessWidget {
  const ResultPage({super.key, required this.quizId});

  final String quizId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ResultCubit>(
      create: (_) => sl<ResultCubit>(param1: quizId)..load(),
      child: Scaffold(
        body: Column(
          children: [
            AppHeader(title: 'Mon résultat', onBack: () => goBack(context)),
            Expanded(
              child: BlocBuilder<ResultCubit, ResultState>(
                builder: (context, state) => StateView(
                  status: state.status,
                  failure: state.failure,
                  onRetry: () => context.read<ResultCubit>().load(),
                  contentBuilder: (_) =>
                      _Content(quizId: quizId, result: state.result!),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.quizId, required this.result});

  final String quizId;
  final AttemptResult result;

  @override
  Widget build(BuildContext context) {
    final rank = result.rank;
    final total = result.participants;
    final summary = [
      if (rank != null && total != null) 'Rang $rank sur $total',
      'terminé en ${formatDuration(result.durationSeconds)}',
    ].join(' · ');

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        AppCard(
          color: AppColors.accent,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Text(
                'Note calculée par le serveur',
                style: TextStyle(fontSize: 13, color: AppColors.ink),
              ),
              const SizedBox(height: 6),
              Text(
                '${result.score} / ${result.maxScore}',
                style: const TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                summary,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: AppColors.ink),
              ),
              if (result.expired) ...[
                const SizedBox(height: 8),
                const Text(
                  'Tentative clôturée automatiquement à l\'expiration du temps.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.ink),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Détail par question',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < result.details.length; i++) ...[
          _DetailCard(number: i + 1, detail: result.details[i]),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 4),
        const Text(
          'Les bonnes réponses ne s\'affichent qu\'après soumission.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () => context.push(QuizPaths.leaderboard(quizId)),
          child: const Text('Voir le classement'),
        ),
      ],
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.number, required this.detail});

  final int number;
  final QuestionResult detail;

  @override
  Widget build(BuildContext context) {
    final earned = detail.pointsEarned;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$number. ${detail.text}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              earned > 0
                  ? StatusChip.success('+$earned')
                  : const StatusChip.neutral('0'),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            detail.isCorrect
                ? 'Ta réponse : ${detail.selectedLabel}'
                : 'Ta réponse : ${detail.selectedLabel} · '
                    'Bonne réponse : ${detail.correctLabel}',
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
