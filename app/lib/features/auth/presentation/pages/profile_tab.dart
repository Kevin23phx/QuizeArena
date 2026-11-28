import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/role_request_status.dart';
import 'package:quizarena/core/session/session_cubit.dart';
import 'package:quizarena/core/storage/token_storage.dart';
import 'package:quizarena/core/theme/app_theme.dart';
import 'package:quizarena/core/widgets/app_card.dart';
import 'package:quizarena/core/widgets/app_header.dart';
import 'package:quizarena/core/widgets/state_view.dart';
import 'package:quizarena/core/widgets/status_chip.dart';

import '../../domain/entities/account.dart';
import '../bloc/account_cubit.dart';

String roleLabel(UserRole role) => switch (role) {
      UserRole.teacher => 'Enseignant',
      UserRole.student => 'Étudiant',
      UserRole.admin => 'Administrateur',
    };

/// Onglet Profil commun aux trois rôles. L'étudiant y demande le statut
/// d'enseignant ; la décision appartient à l'espace administrateur.
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AccountCubit>(
      create: (_) => sl<AccountCubit>()..load(),
      child: const _View(),
    );
  }
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AccountCubit, AccountState>(
      listenWhen: (p, c) => p.noticeId != c.noticeId && c.notice != null,
      listener: (context, state) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(state.notice!))),
      builder: (context, state) {
        final cubit = context.read<AccountCubit>();
        return Column(
          children: [
            const AppHeader(title: 'Profil'),
            Expanded(
              child: StateView(
                status: state.status,
                failure: state.failure,
                onRetry: cubit.load,
                contentBuilder: (_) => RefreshIndicator(
                  onRefresh: cubit.load,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _AccountCard(account: state.account!),
                      if (state.account!.role == UserRole.student) ...[
                        const SizedBox(height: 14),
                        _TeacherRequestCard(
                          account: state.account!,
                          requesting: state.requesting,
                          onRequest: cubit.requestTeacher,
                        ),
                      ],
                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        onPressed: () => context.read<SessionCubit>().signedOut(),
                        icon: const Icon(Icons.logout),
                        label: const Text('Se déconnecter'),
                      ),
                    ],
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

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.account});

  final Account account;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            account.name,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(account.email, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 10),
          StatusChip(
            label: roleLabel(account.role),
            background: AppColors.primarySoft,
            foreground: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

class _TeacherRequestCard extends StatelessWidget {
  const _TeacherRequestCard({
    required this.account,
    required this.requesting,
    required this.onRequest,
  });

  final Account account;
  final bool requesting;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final status = account.roleRequest?.status;
    final pending = status == RoleRequestStatus.pending;
    final rejected = status == RoleRequestStatus.rejected;

    return AppCard(
      color: AppColors.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Statut enseignant',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            pending
                ? 'Votre demande est en attente de validation par un '
                    'administrateur. Tirez vers le bas pour actualiser.'
                : rejected
                    ? 'Votre dernière demande n\'a pas été acceptée. Vous '
                        'pouvez en faire une nouvelle.'
                    : 'Vous êtes étudiant. Pour créer des cours et des quiz, '
                        'demandez le statut d\'enseignant : un administrateur '
                        'validera votre demande.',
            style: const TextStyle(fontSize: 13, color: AppColors.ink),
          ),
          const SizedBox(height: 12),
          if (pending)
            const StatusChip.neutral('Demande en attente')
          else
            FilledButton(
              onPressed: requesting ? null : onRequest,
              child: requesting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : Text(rejected
                      ? 'Refaire une demande'
                      : 'Demander le statut d\'enseignant'),
            ),
        ],
      ),
    );
  }
}
