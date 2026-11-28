import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/theme/app_theme.dart';
import 'package:quizarena/core/widgets/app_header.dart';
import 'package:quizarena/core/widgets/state_view.dart';
import 'package:quizarena/features/quizzes/presentation/quiz_paths.dart';

import '../bloc/courses_bloc.dart';
import 'courses_tab.dart';

/// Onglet Résultats (enseignant) ou Classement (étudiant) de l'accueil :
/// choisir un cours, puis un quiz (QuizPickerPage).
class CoursePickerTab extends StatelessWidget {
  const CoursePickerTab({
    super.key,
    required this.title,
    required this.subtitle,
    required this.target,
  });

  final String title;
  final String subtitle;
  final PickTarget target;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CoursesBloc>(
      create: (_) => sl<CoursesBloc>()..add(const CoursesStarted()),
      child: Column(
        children: [
          AppHeader(title: title),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child:
                Text(subtitle, style: const TextStyle(color: AppColors.muted)),
          ),
          Expanded(
            child: BlocBuilder<CoursesBloc, CoursesState>(
              builder: (context, state) => StateView(
                status: state.status,
                failure: state.failure,
                onRetry: () =>
                    context.read<CoursesBloc>().add(const CoursesRefreshed()),
                emptyMessage: 'Aucun cours pour le moment.',
                contentBuilder: (_) => ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: state.courses.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final course = state.courses[i];
                    return CourseCard(
                      course: course,
                      onTap: () =>
                          context.push(QuizPaths.pick(course.id, target)),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
