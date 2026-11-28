import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/storage/token_storage.dart';
import 'package:quizarena/core/theme/app_theme.dart';
import 'package:quizarena/core/widgets/app_card.dart';
import 'package:quizarena/core/widgets/app_header.dart';
import 'package:quizarena/core/widgets/app_input.dart';
import 'package:quizarena/core/widgets/state_view.dart';

import '../../domain/entities/course.dart';
import '../bloc/courses_bloc.dart';
import '../course_paths.dart';

/// Onglet « Cours » de l'accueil (enseignant ET étudiant : seul l'appel à
/// l'action change). Sans Scaffold : il vit dans la barre d'onglets de HomePage.
class CoursesTab extends StatelessWidget {
  const CoursesTab({super.key, required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CoursesBloc>(
      create: (_) => sl<CoursesBloc>()..add(const CoursesStarted()),
      child: _Body(role: role),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CoursesBloc>();
    final isTeacher = role == UserRole.teacher;

    return Column(
      children: [
        const AppHeader(title: 'Mes cours'),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              children: [
                _HeroCard(
                  title: isTeacher
                      ? 'Créez un nouveau cours'
                      : 'Rejoignez un cours',
                  subtitle: isTeacher
                      ? 'Un code d\'accès est généré pour vos étudiants.'
                      : 'Saisissez le code donné par votre enseignant.',
                  actionLabel: isTeacher ? '+ Nouveau cours' : 'Rejoindre',
                  onAction: () async {
                    await context.push<void>(
                        isTeacher ? CoursePaths.create : CoursePaths.join,);
                    bloc.add(const CoursesRefreshed());
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  textInputAction: TextInputAction.search,
                  decoration: appInput('Rechercher un cours')
                      .copyWith(prefixIcon: const Icon(Icons.search)),
                  onChanged: (v) => bloc.add(CoursesSearchChanged(v.trim())),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: BlocBuilder<CoursesBloc, CoursesState>(
                    builder: (context, state) => Column(
                      children: [
                        if (state.stale)
                          _StaleBanner(
                            offline: state.failure != null,
                            onRetry: () => bloc.add(const CoursesRefreshed()),
                          ),
                        Expanded(
                          child: StateView(
                            status: state.status,
                            failure: state.failure,
                            onRetry: () => bloc.add(const CoursesRefreshed()),
                            emptyMessage: state.query.isNotEmpty
                                ? 'Aucun résultat pour « ${state.query} ».'
                                : isTeacher
                                    ? 'Aucun cours. Créez le premier.'
                                    : 'Vous n\'avez rejoint aucun cours.',
                            contentBuilder: (_) => _CourseList(state: state),
                          ),
                        ),
                      ],
                    ),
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

class _StaleBanner extends StatelessWidget {
  const _StaleBanner({required this.offline, required this.onRetry});

  final bool offline;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            offline ? Icons.cloud_off : Icons.sync,
            size: 16,
            color: offline ? AppColors.error : AppColors.muted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              offline ? 'Hors ligne · données enregistrées' : 'Actualisation…',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: offline ? AppColors.error : AppColors.muted,
              ),
            ),
          ),
          if (offline)
            TextButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.accent,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 13, color: AppColors.ink),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: onAction,
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

class _CourseList extends StatelessWidget {
  const _CourseList({required this.state});

  final CoursesState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CoursesBloc>();
    final extra = state.hasMore ? 1 : 0;

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 12),
      itemCount: state.courses.length + extra,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index >= state.courses.length) {
          return Center(
            child: state.loadingMore
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  )
                : TextButton(
                    onPressed: () => bloc.add(const CoursesNextPageRequested()),
                    child: const Text('Charger plus'),
                  ),
          );
        }
        final course = state.courses[index];
        return CourseCard(
          course: course,
          onTap: () => context.push(CoursePaths.detail(course.id)),
        );
      },
    );
  }
}

/// Carte d'un cours, réutilisée par la liste et par les sélecteurs
/// Résultats / Classement.
class CourseCard extends StatelessWidget {
  const CourseCard({super.key, required this.course, required this.onTap});

  final Course course;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final description = course.description;
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child:
                const Icon(Icons.menu_book_rounded, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                if (description != null && description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.muted),
        ],
      ),
    );
  }
}
