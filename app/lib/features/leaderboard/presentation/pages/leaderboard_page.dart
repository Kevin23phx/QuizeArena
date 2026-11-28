import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/router/navigation.dart';
import 'package:quizarena/core/theme/app_theme.dart';
import 'package:quizarena/core/widgets/app_card.dart';
import 'package:quizarena/core/widgets/app_header.dart';
import 'package:quizarena/core/widgets/initials_avatar.dart';
import 'package:quizarena/core/widgets/state_view.dart';

import '../../domain/entities/leaderboard.dart';
import '../bloc/leaderboard_cubit.dart';

/// Classement d'un quiz, mis à jour automatiquement.
class LeaderboardPage extends StatelessWidget {
  const LeaderboardPage({super.key, required this.quizId});

  final String quizId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LeaderboardCubit>(
      create: (_) => sl<LeaderboardCubit>(param1: quizId)..start(),
      child: Scaffold(
        body: BlocBuilder<LeaderboardCubit, LeaderboardState>(
          builder: (context, state) {
            final title = state.leaderboard?.quizTitle;
            return Column(
              children: [
                AppHeader(
                  title: title == null ? 'Classement' : 'Classement · $title',
                  onBack: () => goBack(context),
                ),
                if (state.leaderboard != null) _LiveBanner(live: state.live),
                Expanded(
                  child: StateView(
                    status: state.status,
                    failure: state.failure,
                    onRetry: () => context.read<LeaderboardCubit>().start(),
                    emptyMessage: 'Personne n\'a encore soumis ce quiz.',
                    contentBuilder: (_) =>
                        _Board(leaderboard: state.leaderboard!),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LiveBanner extends StatelessWidget {
  const _LiveBanner({required this.live});

  final bool live;

  @override
  Widget build(BuildContext context) {
    final color = live ? AppColors.successInk : AppColors.error;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Semantics(
        liveRegion: true,
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                live
                    ? 'Live connecté · mise à jour automatique'
                    : 'Live indisponible · dernier classement connu',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            if (!live)
              TextButton(
                onPressed: () => context.read<LeaderboardCubit>().refresh(),
                child: const Text('Actualiser'),
              ),
          ],
        ),
      ),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.leaderboard});

  final Leaderboard leaderboard;

  @override
  Widget build(BuildContext context) {
    final outside = leaderboard.meOutsideList;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (final e in leaderboard.entries) ...[
          _Row(entry: e, maxScore: leaderboard.maxScore),
          const SizedBox(height: 10),
        ],
        if (outside != null) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Center(
                child: Text('⋯', style: TextStyle(color: AppColors.muted)),),
          ),
          _Row(entry: outside, maxScore: leaderboard.maxScore),
        ],
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry, required this.maxScore});

  final LeaderboardEntry entry;
  final int maxScore;

  static const _medals = {
    1: Color(0xFFFFC857),
    2: Color(0xFFD7DEDE),
    3: Color(0xFFE0A872),
  };

  @override
  Widget build(BuildContext context) {
    final medal = _medals[entry.rank];
    return AppCard(
      color: entry.isMe ? AppColors.primarySoft : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Semantics(
        label:
            'Rang ${entry.rank}, ${entry.displayName}, ${entry.score} points',
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: medal ?? Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Text(
                '${entry.rank}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
            ),
            const SizedBox(width: 10),
            InitialsAvatar(name: entry.displayName, highlight: entry.isMe),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                entry.displayName,
                style: TextStyle(
                  fontWeight: entry.isMe ? FontWeight.w900 : FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            Text(
              '${entry.score}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
