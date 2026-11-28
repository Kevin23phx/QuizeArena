import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/session/session_cubit.dart';
import 'package:quizarena/core/storage/token_storage.dart';
import 'package:quizarena/core/theme/app_theme.dart';
import 'package:quizarena/features/admin/presentation/pages/admin_shell.dart';
import 'package:quizarena/features/auth/presentation/pages/profile_tab.dart';
import 'package:quizarena/features/quizzes/presentation/quiz_paths.dart';

import 'course_picker_tab.dart';
import 'courses_tab.dart';

/// Oriente chaque utilisateur vers son espace selon son rôle.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;

    if (session is! SessionAuthenticated) {
      return const SizedBox.shrink();
    }

    if (session.role == UserRole.admin) {
      return const AdminShell(key: ValueKey(UserRole.admin));
    }

    return _MemberShell(
      key: ValueKey(session.role),
      role: session.role,
    );
  }
}

/// Espace des étudiants et des enseignants.
class _MemberShell extends StatefulWidget {
  const _MemberShell({
    super.key,
    required this.role,
  });

  final UserRole role;

  @override
  State<_MemberShell> createState() => _MemberShellState();
}

class _MemberShellState extends State<_MemberShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final isTeacher = widget.role == UserRole.teacher;

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          CoursesTab(role: widget.role),
          CoursePickerTab(
            title: isTeacher ? 'Résultats' : 'Classement',
            subtitle: isTeacher
                ? 'Choisissez un cours puis un quiz pour voir les résultats.'
                : 'Choisissez un cours puis un quiz pour voir le classement.',
            target: isTeacher ? PickTarget.results : PickTarget.leaderboard,
          ),
          const ProfileTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primarySoft,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Cours',
          ),
          NavigationDestination(
            icon: Icon(
              isTeacher
                  ? Icons.bar_chart_outlined
                  : Icons.emoji_events_outlined,
            ),
            selectedIcon: Icon(
              isTeacher ? Icons.bar_chart_rounded : Icons.emoji_events,
            ),
            label: isTeacher ? 'Résultats' : 'Classement',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}