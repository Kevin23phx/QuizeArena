import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/format.dart';
import 'package:quizarena/core/theme/app_theme.dart';
import 'package:quizarena/core/widgets/app_card.dart';
import 'package:quizarena/core/widgets/app_header.dart';
import 'package:quizarena/core/widgets/initials_avatar.dart';
import 'package:quizarena/core/widgets/state_view.dart';

import '../../domain/entities/admin_entities.dart';
import '../bloc/role_requests_bloc.dart';

/// Demandes de passage au statut enseignant, à accepter ou refuser.
class RoleRequestsTab extends StatelessWidget {
  const RoleRequestsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<RoleRequestsBloc>(
      create: (_) => sl<RoleRequestsBloc>()..add(const RoleRequestsStarted()),
      child: const _View(),
    );
  }
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<RoleRequestsBloc>();
    return BlocConsumer<RoleRequestsBloc, RoleRequestsState>(
      listenWhen: (p, c) => p.noticeId != c.noticeId && c.notice != null,
      listener: (context, state) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(state.notice!))),
      builder: (context, state) {
        return Column(
          children: [
            AppHeader(
              title: state.requests.isEmpty
                  ? 'Demandes enseignant'
                  : 'Demandes enseignant · ${state.requests.length}',
            ),
            Expanded(
              child: StateView(
                status: state.status,
                failure: state.failure,
                onRetry: () => bloc.add(const RoleRequestsRefreshed()),
                emptyMessage: 'Aucune demande en attente.',
                contentBuilder: (_) => RefreshIndicator(
                  onRefresh: () async => bloc.add(const RoleRequestsRefreshed()),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: state.requests.length + (state.hasMore ? 1 : 0),
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      if (i >= state.requests.length) {
                        return Center(
                          child: state.loadingMore
                              ? const CircularProgressIndicator()
                              : TextButton(
                                  onPressed: () => bloc.add(
                                      const RoleRequestsNextPageRequested()),
                                  child: const Text('Charger plus'),
                                ),
                        );
                      }
                      return _RequestCard(item: state.requests[i]);
                    },
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.item});

  final RoleRequestItem item;

  Future<void> _confirm(BuildContext context, {required bool approve}) async {
    final bloc = context.read<RoleRequestsBloc>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(approve ? 'Accepter la demande ?' : 'Refuser la demande ?'),
        content: Text(
          approve
              ? '${item.userName} pourra créer des cours et des quiz.'
              : '${item.userName} restera étudiant et pourra refaire une demande.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(approve ? 'Accepter' : 'Refuser'),
          ),
        ],
      ),
    );
    if (ok == true) {
      bloc.add(RoleRequestDecided(item.id, approve: approve));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialsAvatar(name: item.userName),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.userName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      item.email,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Demandée le ${formatDateTime(item.createdAt)}',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: () => _confirm(context, approve: false),
                  child: const Text('Refuser'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: () => _confirm(context, approve: true),
                  child: const Text('Accepter'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
