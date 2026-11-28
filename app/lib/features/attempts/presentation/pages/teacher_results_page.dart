import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/format.dart';
import 'package:quizarena/core/router/navigation.dart';
import 'package:quizarena/core/theme/app_theme.dart';
import 'package:quizarena/core/widgets/app_card.dart';
import 'package:quizarena/core/widgets/app_header.dart';
import 'package:quizarena/core/widgets/app_input.dart';
import 'package:quizarena/core/widgets/initials_avatar.dart';
import 'package:quizarena/core/widgets/segmented_tabs.dart';
import 'package:quizarena/core/widgets/state_view.dart';

import '../../domain/entities/quiz_results.dart';
import '../bloc/question_stats_cubit.dart';
import '../bloc/teacher_results_bloc.dart';

/// Résultats d'un quiz (enseignant) : par étudiant et par question.
class TeacherResultsPage extends StatelessWidget {
  const TeacherResultsPage({super.key, required this.quizId});

  final String quizId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<TeacherResultsBloc>(
          create: (_) => sl<TeacherResultsBloc>(param1: quizId)
            ..add(const TeacherResultsStarted()),
        ),
        BlocProvider<QuestionStatsCubit>(
          create: (_) => sl<QuestionStatsCubit>(param1: quizId)..load(),
        ),
      ],
      child: const _View(),
    );
  }
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final title = context.select<TeacherResultsBloc, String>(
      (b) => b.state.summary?.quizTitle ?? '',
    );

    return Scaffold(
      body: Column(
        children: [
          AppHeader(
            title: title.isEmpty ? 'Résultats' : 'Résultats · $title',
            onBack: () => goBack(context),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: SegmentedTabs(
              labels: const ['Étudiants', 'Par question'],
              index: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
          ),
          Expanded(
            child: _tab == 0 ? const _StudentsTab() : const _QuestionsTab(),
          ),
        ],
      ),
    );
  }
}

class _StudentsTab extends StatelessWidget {
  const _StudentsTab();

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<TeacherResultsBloc>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: BlocBuilder<TeacherResultsBloc, TeacherResultsState>(
        builder: (context, state) {
          final summary = state.summary;
          return Column(
            children: [
              if (summary != null) _Tiles(summary: summary),
              if (summary != null) const SizedBox(height: 12),
              TextField(
                textInputAction: TextInputAction.search,
                decoration: appInput('Filtrer par étudiant')
                    .copyWith(prefixIcon: const Icon(Icons.search)),
                onChanged: (v) =>
                    bloc.add(TeacherResultsFilterChanged(v.trim())),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: StateView(
                  status: state.status,
                  failure: state.failure,
                  onRetry: () => bloc.add(const TeacherResultsRefreshed()),
                  emptyMessage: state.query.isNotEmpty
                      ? 'Aucun étudiant pour « ${state.query} ».'
                      : 'Aucune tentative pour le moment.',
                  contentBuilder: (_) => _StudentList(state: state),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles({required this.summary});

  final QuizResultsSummary summary;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Tile(
            value: '${summary.attemptCount}',
            label: 'tentatives',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _Tile(
            value: formatScore(summary.averageScore),
            label: 'moyenne / ${summary.maxScore}',
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.primarySoft,
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: AppColors.primary,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _StudentList extends StatelessWidget {
  const _StudentList({required this.state});

  final TeacherResultsState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<TeacherResultsBloc>();
    final extra = state.hasMore ? 1 : 0;
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: state.students.length + extra,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index >= state.students.length) {
          return Center(
            child: state.loadingMore
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  )
                : TextButton(
                    onPressed: () =>
                        bloc.add(const TeacherResultsNextPageRequested()),
                    child: const Text('Charger plus'),
                  ),
          );
        }
        final s = state.students[index];
        return AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              InitialsAvatar(name: s.studentName),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  s.studentName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                '${s.score} / ${s.maxScore}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QuestionsTab extends StatelessWidget {
  const _QuestionsTab();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: BlocBuilder<QuestionStatsCubit, QuestionStatsState>(
        builder: (context, state) => StateView(
          status: state.status,
          failure: state.failure,
          onRetry: () => context.read<QuestionStatsCubit>().load(),
          emptyMessage: 'Aucune question dans ce quiz.',
          contentBuilder: (_) => ListView.separated(
            padding: const EdgeInsets.only(bottom: 16),
            itemCount: state.stats.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _StatCard(stat: state.stats[i]),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.stat});

  final QuestionStat stat;

  @override
  Widget build(BuildContext context) {
    final percent = (stat.correctRate * 100).round();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${stat.order}. ${stat.text}',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: stat.correctRate,
              backgroundColor: AppColors.neutralBg,
              valueColor: AlwaysStoppedAnimation(
                percent >= 50 ? AppColors.primary : AppColors.error,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$percent % de réussite · ${stat.correctCount}/${stat.answeredCount} bonnes réponses',
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
