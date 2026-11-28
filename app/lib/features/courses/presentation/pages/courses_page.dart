import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../domain/entities/course.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/session/session_cubit.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/widgets/state_view.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../cubit/courses_cubit.dart';

class CoursesPage extends StatelessWidget {
  const CoursesPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => sl<AuthCubit>(),
        child: BlocProvider(
          create: (_) => sl<CoursesCubit>()..load(),
          child: const _CoursesView(),
        ),
      );
}

class _CoursesView extends StatelessWidget {
  const _CoursesView();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;
    final role =
        session is SessionAuthenticated ? session.role : UserRole.student;
    final teacher = role == UserRole.teacher;
    return Scaffold(
      appBar: AppBar(
        title: Text(teacher ? 'Mes cours' : 'Mes cours rejoints'),
        actions: [
          if (!teacher)
            IconButton(
              tooltip: 'Rejoindre un cours',
              icon: const Icon(Icons.add_link),
              onPressed: () => _joinCourse(context),
            ),
          if (teacher)
            IconButton(
              tooltip: 'Créer un cours',
              icon: const Icon(Icons.add),
              onPressed: () => _createCourse(context),
            ),
          IconButton(
            tooltip: 'Déconnexion',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthCubit>().logout(),
          ),
        ],
      ),
      body: BlocBuilder<CoursesCubit, CoursesState>(
        builder: (context, state) => StateView(
          status: switch (state.status) {
            CoursesStatus.loading => ViewStatus.loading,
            CoursesStatus.empty => ViewStatus.empty,
            CoursesStatus.error => ViewStatus.error,
            CoursesStatus.content => ViewStatus.content,
          },
          failure: state.failure,
          onRetry: () => context.read<CoursesCubit>().load(),
          emptyMessage: teacher
              ? 'Crée ton premier cours.'
              : 'Tu n’as rejoint aucun cours.',
          contentBuilder: (_) => RefreshIndicator(
            onRefresh: () => context.read<CoursesCubit>().load(),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: state.courses.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final course = state.courses[index];
                final pending = course.id.startsWith('pending-');
                return Card(
                  child: ListTile(
                    title: Text(
                      pending ? '${course.name} (création…)' : course.name,
                    ),
                    subtitle: Text(
                      course.description.isEmpty
                          ? (teacher && course.joinCode != null
                              ? 'Code : ${course.joinCode}'
                              : 'Cours QuizArena')
                          : '${course.description}${teacher && course.joinCode != null ? '\nCode : ${course.joinCode}' : ''}',
                    ),
                    isThreeLine: teacher && course.joinCode != null,
                    trailing: pending
                        ? const Icon(Icons.hourglass_top)
                        : teacher
                            ? IconButton(
                                tooltip: 'Modifier le cours',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _editCourse(context, course),
                              )
                            : const Icon(Icons.chevron_right),
                    onLongPress: teacher && !pending
                        ? () => _editCourse(context, course)
                        : null,
                    onTap: pending
                        ? null
                        : () => context.push('/courses/${course.id}/quizzes'),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _joinCourse(BuildContext context) async {
    final code = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rejoindre un cours'),
        content: TextField(
          controller: code,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'Code du cours'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Rejoindre'),
          ),
        ],
      ),
    );
    if (submitted != true || !context.mounted) return;
    final failure = await context.read<CoursesCubit>().join(code.text);
    if (context.mounted && failure != null) {
      _showMessage(context, failure.message);
    }
  }

  Future<void> _createCourse(BuildContext context) async {
    final name = TextEditingController();
    final description = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Créer un cours'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Nom'),
            ),
            TextField(
              controller: description,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Créer'),
          ),
        ],
      ),
    );
    if (submitted != true || !context.mounted) return;
    final failure = await context.read<CoursesCubit>().create(
          name: name.text,
          description: description.text,
        );
    if (context.mounted && failure != null) {
      _showMessage(context, failure.message);
    }
  }

  Future<void> _editCourse(BuildContext context, Course course) async {
    final name = TextEditingController(text: course.name);
    final description = TextEditingController(text: course.description);
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Modifier le cours'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Nom'),
            ),
            TextField(
              controller: description,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    if (submitted != true || !context.mounted) return;
    final failure = await context.read<CoursesCubit>().update(
          course: course,
          name: name.text,
          description: description.text,
        );
    if (context.mounted && failure != null) {
      _showMessage(context, failure.message);
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
