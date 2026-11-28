import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/widgets/state_view.dart';
import '../cubit/leaderboard_cubit.dart';

class LeaderboardPage extends StatelessWidget {
  const LeaderboardPage({super.key, required this.quizId});
  final String quizId;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => sl<LeaderboardCubit>(param1: quizId)..load(),
        child: Scaffold(
          appBar: AppBar(title: const Text('Classement du quiz')),
          body: BlocBuilder<LeaderboardCubit, LeaderboardState>(
            builder: (context, state) => StateView(
              status: switch (state.status) {
                LeaderboardStatus.loading => ViewStatus.loading,
                LeaderboardStatus.empty => ViewStatus.empty,
                LeaderboardStatus.error => ViewStatus.error,
                LeaderboardStatus.content => ViewStatus.content,
              },
              failure: state.failure,
              onRetry: () => context.read<LeaderboardCubit>().load(),
              emptyMessage: 'Aucun résultat enregistré pour ce quiz.',
              contentBuilder: (_) => RefreshIndicator(
                onRefresh: () => context.read<LeaderboardCubit>().load(),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: state.entries.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final entry = state.entries[index];
                    return ListTile(
                      leading: CircleAvatar(child: Text('${entry.rank}')),
                      title: Text(entry.studentName),
                      trailing: Text(
                        '${entry.score} / ${entry.totalPoints}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
}
