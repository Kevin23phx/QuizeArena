import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/router/navigation.dart';
import 'package:quizarena/core/theme/app_theme.dart';
import 'package:quizarena/core/widgets/app_card.dart';
import 'package:quizarena/core/widgets/app_header.dart';
import 'package:quizarena/core/widgets/state_view.dart';

import '../bloc/quizzes_bloc.dart';
import '../quiz_paths.dart';

/// Choix d'un quiz d'un cours, pour ouvrir ses résultats (enseignant) ou son
/// classement. Atteint depuis les onglets Résultats / Classement de l'accueil.
class QuizPickerPage extends StatelessWidget {
  const QuizPickerPage(
      {super.key, required this.courseId, required this.target,});

  final String courseId;
  final PickTarget target;

  @override
  Widget build(BuildContext context) {
    final title = target == PickTarget.results
        ? 'Résultats · choisir un quiz'
        : 'Classement · choisir un quiz';

    return BlocProvider<QuizzesBloc>(
      create: (_) =>
          sl<QuizzesBloc>(param1: courseId)..add(const QuizzesStarted()),
      child: Scaffold(
        body: Column(
          children: [
            AppHeader(title: title, onBack: () => goBack(context)),
            Expanded(
              child: BlocBuilder<QuizzesBloc, QuizzesState>(
                builder: (context, state) => StateView(
                  status: state.status,
                  failure: state.failure,
                  onRetry: () =>
                      context.read<QuizzesBloc>().add(const QuizzesRefreshed()),
                  emptyMessage: 'Aucun quiz dans ce cours.',
                  contentBuilder: (_) => ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: state.quizzes.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final quiz = state.quizzes[i];
                      return AppCard(
                        onTap: () => context.push(
                          target == PickTarget.results
                              ? QuizPaths.results(quiz.id)
                              : QuizPaths.leaderboard(quiz.id),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                quiz.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                            const Icon(Icons.chevron_right,
                                color: AppColors.muted,),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
