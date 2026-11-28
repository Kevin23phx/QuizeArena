import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/storage/token_storage.dart';
import 'package:quizarena/core/theme/app_theme.dart';
import 'package:quizarena/core/widgets/app_card.dart';
import 'package:quizarena/core/widgets/app_header.dart';
import 'package:quizarena/core/widgets/app_input.dart';
import 'package:quizarena/core/widgets/initials_avatar.dart';
import 'package:quizarena/core/widgets/state_view.dart';
import 'package:quizarena/core/widgets/status_chip.dart';
import 'package:quizarena/features/auth/presentation/pages/profile_tab.dart'
    show roleLabel;

import '../../domain/entities/admin_entities.dart';
import '../bloc/users_bloc.dart';

/// Tous les comptes : recherche et changement de rôle étudiant <-> enseignant.
class UsersTab extends StatelessWidget {
  const UsersTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<UsersBloc>(
      create: (_) => sl<UsersBloc>()..add(const UsersStarted()),
      child: const _View(),
    );
  }
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<UsersBloc>();
    return BlocConsumer<UsersBloc, UsersState>(
      listenWhen: (p, c) => p.noticeId != c.noticeId && c.notice != null,
      listener: (context, state) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(state.notice!))),
      builder: (context, state) {
        return Column(
          children: [
            const AppHeader(title: 'Utilisateurs'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: TextField(
                textInputAction: TextInputAction.search,
                decoration: appInput('Rechercher un compte')
                    .copyWith(prefixIcon: const Icon(Icons.search)),
                onChanged: (v) => bloc.add(UsersSearchChanged(v.trim())),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StateView(
                status: state.status,
                failure: state.failure,
                onRetry: () => bloc.add(const UsersRefreshed()),
                emptyMessage: state.query.isNotEmpty
                    ? 'Aucun compte pour « ${state.query} ».'
                    : 'Aucun compte.',
                contentBuilder: (_) => ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: state.users.length + (state.hasMore ? 1 : 0),
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    if (i >= state.users.length) {
                      return Center(
                        child: state.loadingMore
                            ? const CircularProgressIndicator()
                            : TextButton(
                                onPressed: () =>
                                    bloc.add(const UsersNextPageRequested()),
                                child: const Text('Charger plus'),
                              ),
                      );
                    }
                    return _UserCard(user: state.users[i]);
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user});

  final AdminUser user;

  Future<void> _change(BuildContext context, UserRole role) async {
    final bloc = context.read<UsersBloc>();
    final toTeacher = role == UserRole.teacher;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(toTeacher ? 'Passer en enseignant ?' : 'Repasser en étudiant ?'),
        content: Text(
          toTeacher
              ? '${user.name} pourra créer des cours et des quiz.'
              : '${user.name} perdra l\'accès à la création de cours et de quiz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    if (ok == true) bloc.add(UserRoleChangeRequested(user.id, role));
  }

  @override
  Widget build(BuildContext context) {
    final chip = switch (user.role) {
      UserRole.teacher => const StatusChip.success('Enseignant'),
      UserRole.student => StatusChip(
          label: roleLabel(UserRole.student),
          background: AppColors.primarySoft,
          foreground: AppColors.primary,
        ),
      UserRole.admin => const StatusChip.neutral('Administrateur'),
    };

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          InitialsAvatar(name: user.name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  user.email,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const SizedBox(height: 6),
                chip,
              ],
            ),
          ),
          if (user.canChangeRole)
            PopupMenuButton<UserRole>(
              tooltip: 'Changer le rôle',
              onSelected: (role) => _change(context, role),
              itemBuilder: (_) => [
                if (user.role != UserRole.teacher)
                  const PopupMenuItem(
                    value: UserRole.teacher,
                    child: Text('Passer enseignant'),
                  ),
                if (user.role != UserRole.student)
                  const PopupMenuItem(
                    value: UserRole.student,
                    child: Text('Repasser étudiant'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
