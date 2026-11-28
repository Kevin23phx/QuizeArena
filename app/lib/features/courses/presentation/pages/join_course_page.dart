import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/router/navigation.dart';
import 'package:quizarena/core/widgets/app_header.dart';
import 'package:quizarena/core/widgets/app_input.dart';

import '../bloc/join_course_cubit.dart';
import '../course_paths.dart';

/// Rejoindre un cours par code (étudiant). Succès : on ouvre le cours.
class JoinCoursePage extends StatelessWidget {
  const JoinCoursePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JoinCourseCubit>(
      create: (_) => sl<JoinCourseCubit>(),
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
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<JoinCourseCubit, JoinCourseState>(
      listenWhen: (p, c) => p.status != c.status,
      listener: (context, state) {
        final id = state.joinedCourseId;
        if (state.status == JoinStatus.success && id != null) {
          context.pushReplacement(CoursePaths.detail(id));
        }
      },
      builder: (context, state) {
        final submitting = state.status == JoinStatus.submitting;
        final cubit = context.read<JoinCourseCubit>();
        return Scaffold(
          body: Column(
            children: [
              AppHeader(
                title: 'Rejoindre un cours',
                onBack: () => goBack(context),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Text(
                      'Saisissez le code fourni par votre enseignant.',
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _code,
                      enabled: !submitting,
                      maxLength: 32,
                      autofocus: true,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.done,
                      onSubmitted: cubit.submit,
                      decoration: appInput(
                        'Code du cours',
                        hint: 'Ex. K7F2QX',
                        errorText: state.codeError,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed:
                          submitting ? null : () => cubit.submit(_code.text),
                      child: submitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : const Text('Rejoindre'),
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
}
