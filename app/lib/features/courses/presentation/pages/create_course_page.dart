import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/router/navigation.dart';
import 'package:quizarena/core/theme/app_theme.dart';
import 'package:quizarena/core/widgets/app_card.dart';
import 'package:quizarena/core/widgets/app_header.dart';
import 'package:quizarena/core/widgets/app_input.dart';

import '../bloc/create_course_cubit.dart';

/// Création d'un cours (enseignant). Le code d'accès est généré par le serveur
/// et affiché une fois le cours créé.
class CreateCoursePage extends StatelessWidget {
  const CreateCoursePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CreateCourseCubit>(
      create: (_) => sl<CreateCourseCubit>(),
      child: const _Form(),
    );
  }
}

class _Form extends StatefulWidget {
  const _Form();

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final _name = TextEditingController();
  final _description = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CreateCourseCubit, CreateCourseState>(
      builder: (context, state) {
        final cubit = context.read<CreateCourseCubit>();
        final submitting = state.status == CreateStatus.submitting;
        final created = state.created;

        return Scaffold(
          body: Column(
            children: [
              AppHeader(title: 'Nouveau cours', onBack: () => goBack(context)),
              Expanded(
                child: created != null
                    ? _Created(
                        code: created.joinCode, onDone: () => context.pop(),)
                    : ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          TextField(
                            controller: _name,
                            enabled: !submitting,
                            textInputAction: TextInputAction.next,
                            decoration: appInput(
                              'Nom du cours',
                              errorText: state.fieldError('name') ??
                                  _generalError(state),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _description,
                            enabled: !submitting,
                            minLines: 3,
                            maxLines: 5,
                            decoration: appInput(
                              'Description (facultatif)',
                              errorText: state.fieldError('description'),
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: submitting
                                ? null
                                : () => cubit.submit(
                                      name: _name.text,
                                      description: _description.text,
                                    ),
                            child: submitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2.5,),
                                  )
                                : const Text('Créer le cours'),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Erreur non liée à un champ (réseau, serveur, 403) affichée sous le nom.
  String? _generalError(CreateCourseState state) {
    final f = state.failure;
    if (f == null || f is ValidationFailure) return null;
    return f.message;
  }
}

class _Created extends StatelessWidget {
  const _Created({required this.code, required this.onDone});

  final String? code;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Cours créé. Partagez ce code avec vos étudiants :',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        AppCard(
          color: AppColors.accent,
          child: Center(
            child: SelectableText(
              code ?? '—',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 4,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(onPressed: onDone, child: const Text('Terminer')),
      ],
    );
  }
}
