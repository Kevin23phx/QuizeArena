import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/error/failure.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../domain/entities/admin_user.dart';
import '../../domain/entities/role_request.dart';
import '../cubit/admin_cubit.dart';

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => sl<AdminCubit>()..load()),
            BlocProvider(create: (_) => sl<AuthCubit>()),
          ],
          child: const _AdminView(),
        ),
      );
}

class _AdminView extends StatelessWidget {
  const _AdminView();

  @override
  Widget build(BuildContext context) => BlocBuilder<AdminCubit, AdminState>(
        builder: (context, state) => Scaffold(
          appBar: AppBar(
            title: const Text('Administration'),
            actions: [
              IconButton(
                tooltip: 'Déconnexion',
                onPressed: () => context.read<AuthCubit>().logout(),
                icon: const Icon(Icons.logout),
              ),
            ],
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Comptes'),
                Tab(text: 'Demandes professeur'),
              ],
            ),
          ),
          body: switch (state.status) {
            AdminStatus.loading => const Center(
                child: CircularProgressIndicator(),
              ),
            AdminStatus.error => _LoadError(
                message: state.failure?.message ?? 'Chargement impossible.',
                onRetry: () => context.read<AdminCubit>().load(),
              ),
            AdminStatus.content => TabBarView(
                children: [
                  _UsersTab(state: state),
                  _RoleRequestsTab(state: state),
                ],
              ),
          },
        ),
      );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
            ],
          ),
        ),
      );
}

class _UsersTab extends StatelessWidget {
  const _UsersTab({required this.state});

  final AdminState state;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: 'Rechercher par nom ou e-mail',
                suffixIcon: state.loadingUsers
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        tooltip: 'Rechercher',
                        icon: const Icon(Icons.search),
                        onPressed: () => _search(
                          context,
                          state.query,
                        ),
                      ),
              ),
              onChanged: (value) => context.read<AdminCubit>().setQuery(value),
              onSubmitted: (value) => _search(context, value),
            ),
          ),
          Expanded(
            child: state.users.isEmpty
                ? Center(
                    child: Text(
                      state.query.isEmpty
                          ? 'Aucun compte.'
                          : 'Aucun compte trouvé.',
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => context.read<AdminCubit>().load(),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(12),
                      itemCount:
                          state.users.length + (state.hasMoreUsers ? 1 : 0),
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        if (index >= state.users.length) {
                          return Center(
                            child: TextButton(
                              onPressed: state.loadingMoreUsers
                                  ? null
                                  : () => _loadMoreUsers(context),
                              child: Text(
                                state.loadingMoreUsers
                                    ? 'Chargement…'
                                    : 'Charger plus de comptes',
                              ),
                            ),
                          );
                        }
                        final user = state.users[index];
                        return _AdminUserTile(
                          user: user,
                          enabled: !state.actionLoading,
                          onAction: (action) =>
                              _handleUserAction(context, user, action),
                        );
                      },
                    ),
                  ),
          ),
        ],
      );

  Future<void> _search(BuildContext context, String query) async {
    final failure = await context.read<AdminCubit>().searchUsers(query);
    if (failure != null && context.mounted) {
      _showMessage(context, failure.message);
    }
  }

  Future<void> _loadMoreUsers(BuildContext context) async {
    final failure = await context.read<AdminCubit>().loadMoreUsers();
    if (failure != null && context.mounted) {
      _showMessage(context, failure.message);
    }
  }
}

enum _UserAction { promote, demote, deactivate, reactivate }

class _AdminUserTile extends StatelessWidget {
  const _AdminUserTile({
    required this.user,
    required this.enabled,
    required this.onAction,
  });

  final AdminUser user;
  final bool enabled;
  final ValueChanged<_UserAction> onAction;

  @override
  Widget build(BuildContext context) {
    final roleLabel = switch (user.role) {
      ManagedUserRole.student => 'Étudiant',
      ManagedUserRole.teacher => 'Professeur',
      ManagedUserRole.admin => 'Administrateur',
    };

    return ListTile(
      title: Text(user.name),
      subtitle: Text(
        '${user.email}\n$roleLabel · ${user.isActive ? 'Actif' : 'Désactivé'}',
      ),
      isThreeLine: true,
      trailing: user.role == ManagedUserRole.admin
          ? const Icon(Icons.shield_outlined)
          : PopupMenuButton<_UserAction>(
              enabled: enabled,
              tooltip: 'Gérer le compte',
              onSelected: onAction,
              itemBuilder: (_) => [
                if (user.role == ManagedUserRole.student)
                  const PopupMenuItem(
                    value: _UserAction.promote,
                    child: Text('Promouvoir professeur'),
                  ),
                if (user.role == ManagedUserRole.teacher)
                  const PopupMenuItem(
                    value: _UserAction.demote,
                    child: Text('Rétrograder étudiant'),
                  ),
                PopupMenuItem(
                  value: user.isActive
                      ? _UserAction.deactivate
                      : _UserAction.reactivate,
                  child: Text(
                    user.isActive
                        ? 'Désactiver le compte'
                        : 'Réactiver le compte',
                  ),
                ),
              ],
            ),
    );
  }
}

Future<void> _handleUserAction(
  BuildContext context,
  AdminUser user,
  _UserAction action,
) async {
  final cubit = context.read<AdminCubit>();
  Failure? failure;
  String successMessage;

  switch (action) {
    case _UserAction.promote:
      if (!await _confirm(
        context,
        'Promouvoir ${user.name} ?',
        'Ce compte pourra créer et gérer ses propres cours et quiz.',
      )) {
        return;
      }
      failure = await cubit.updateUserRole(
        userId: user.id,
        role: ManagedUserRole.teacher,
      );
      successMessage = 'Le compte est maintenant professeur.';
    case _UserAction.demote:
      if (!await _confirm(
        context,
        'Rétrograder ${user.name} ?',
        'Le compte perdra ses droits de professeur.',
      )) {
        return;
      }
      failure = await cubit.updateUserRole(
        userId: user.id,
        role: ManagedUserRole.student,
      );
      successMessage = 'Le compte est maintenant étudiant.';
    case _UserAction.deactivate:
      if (!await _confirm(
        context,
        'Désactiver ${user.name} ?',
        'La connexion sera bloquée. Ses cours, réponses et résultats seront conservés.',
      )) {
        return;
      }
      failure = await cubit.updateUserStatus(
        userId: user.id,
        isActive: false,
      );
      successMessage = 'Le compte a été désactivé.';
    case _UserAction.reactivate:
      failure = await cubit.updateUserStatus(
        userId: user.id,
        isActive: true,
      );
      successMessage = 'Le compte a été réactivé.';
  }

  if (context.mounted) {
    _showMessage(context, failure?.message ?? successMessage);
  }
}

class _RoleRequestsTab extends StatelessWidget {
  const _RoleRequestsTab({required this.state});

  final AdminState state;

  @override
  Widget build(BuildContext context) {
    if (state.roleRequests.isEmpty && !state.hasMoreRoleRequests) {
      return const Center(child: Text('Aucune demande en attente.'));
    }
    return RefreshIndicator(
      onRefresh: () => context.read<AdminCubit>().load(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount:
            state.roleRequests.length + (state.hasMoreRoleRequests ? 1 : 0),
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          if (index >= state.roleRequests.length) {
            return Center(
              child: TextButton(
                onPressed: state.loadingMoreRoleRequests
                    ? null
                    : () => _loadMoreRequests(context),
                child: Text(
                  state.loadingMoreRoleRequests
                      ? 'Chargement…'
                      : 'Charger plus de demandes',
                ),
              ),
            );
          }
          final request = state.roleRequests[index];
          return ListTile(
            title: Text(request.userName),
            subtitle: Text(request.email),
            trailing: Wrap(
              spacing: 4,
              children: [
                IconButton(
                  tooltip: 'Refuser',
                  onPressed: state.actionLoading
                      ? null
                      : () => _decide(context, request, approve: false),
                  icon: const Icon(Icons.close, color: Colors.red),
                ),
                IconButton(
                  tooltip: 'Approuver comme professeur',
                  onPressed: state.actionLoading
                      ? null
                      : () => _decide(context, request, approve: true),
                  icon: const Icon(Icons.check, color: Colors.green),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _loadMoreRequests(BuildContext context) async {
    final failure = await context.read<AdminCubit>().loadMoreRoleRequests();
    if (failure != null && context.mounted) {
      _showMessage(context, failure.message);
    }
  }

  Future<void> _decide(
    BuildContext context,
    RoleRequest request, {
    required bool approve,
  }) async {
    final decision = approve ? 'approuver' : 'refuser';
    if (!await _confirm(
      context,
      '${decision[0].toUpperCase()}${decision.substring(1)} la demande ?',
      '${request.userName} (${request.email})',
    )) {
      return;
    }
    if (!context.mounted) return;
    final failure = await context.read<AdminCubit>().decideRoleRequest(
          requestId: request.id,
          approve: approve,
        );
    if (!context.mounted) return;
    _showMessage(
      context,
      failure?.message ??
          (approve
              ? 'La demande a été approuvée.'
              : 'La demande a été refusée.'),
    );
  }
}

Future<bool> _confirm(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    ) ??
    false;

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
