import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/router/navigation.dart';
import 'package:quizarena/core/session/session_cubit.dart';
import 'package:quizarena/core/storage/token_storage.dart';
import 'package:quizarena/core/theme/app_theme.dart';
import 'package:quizarena/core/widgets/app_card.dart';
import 'package:quizarena/core/widgets/app_header.dart';
import 'package:quizarena/core/widgets/state_view.dart';
import 'package:quizarena/features/quizzes/presentation/pages/quiz_list_view.dart';

import '../bloc/course_detail_cubit.dart';

/// Détail d'un cours : en-tête, code d'accès (enseignant propriétaire
/// uniquement : le serveur ne l'envoie pas aux étudiants) et liste des quiz.
///
/// L'onglet « Membres » du wireframe n'est PAS implémenté : le contrat
/// Courses n'expose aucun endpoint de membres.
class CourseDetailPage extends StatelessWidget {
  const CourseDetailPage({super.key, required this.courseId});

  final String courseId;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;
    if (session is! SessionAuthenticated) return const SizedBox.shrink();

    return BlocProvider<CourseDetailCubit>(
      create: (_) => sl<CourseDetailCubit>(param1: courseId)..load(),
      child: _View(role: session.role),
    );
  }
}

class _View extends StatelessWidget {
  const _View({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CourseDetailCubit, CourseDetailState>(
      builder: (context, state) {
        final course = state.course;
        return Scaffold(
          body: Column(
            children: [
              AppHeader(
                title: course?.name ?? 'Cours',
                onBack: () => goBack(context),
              ),
              Expanded(
                child: StateView(
                  status: state.status,
                  failure: state.failure,
                  onRetry: () => context.read<CourseDetailCubit>().load(),
                  contentBuilder: (_) {
                    final c = course!;
                    final code = c.joinCode;
                    final description = c.description;
                    return Column(
                      children: [
                        if (description != null && description.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(description,
                                  style:
                                      const TextStyle(color: AppColors.muted),),
                            ),
                          ),
                        if (code != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                            child: _JoinCodeCard(code: code),
                          ),
                        Expanded(
                          child: QuizListView(courseId: c.id, role: role),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _JoinCodeCard extends StatelessWidget {
  const _JoinCodeCard({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.accent,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Code du cours',
                    style: TextStyle(fontSize: 12, color: AppColors.ink),),
                SelectableText(
                  code,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copier le code',
            icon: const Icon(Icons.copy, color: AppColors.ink),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await Clipboard.setData(ClipboardData(text: code));
              messenger.showSnackBar(
                const SnackBar(content: Text('Code copié')),
              );
            },
          ),
        ],
      ),
    );
  }
}
