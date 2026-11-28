import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quizarena/core/config.dart';
import 'package:quizarena/core/di/service_locator.dart';
import 'package:quizarena/core/theme/app_theme.dart';
import 'package:quizarena/core/widgets/app_input.dart';
import 'package:quizarena/core/widgets/segmented_tabs.dart';

import '../bloc/auth_cubit.dart';

/// Connexion / inscription (un seul écran, deux modes comme le wireframe).
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthCubit>(
      create: (_) => sl<AuthCubit>(),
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
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit(AuthCubit cubit) => cubit.submit(
        name: _name.text,
        email: _email.text,
        password: _password.text,
      );

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthFormState>(
      builder: (context, state) {
        final cubit = context.read<AuthCubit>();
        final isLogin = state.mode == AuthMode.login;
        final busy = state.status == AuthStatus.submitting;

        return Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                const _Brand(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SegmentedTabs(
                        labels: const ['Connexion', 'Inscription'],
                        index: isLogin ? 0 : 1,
                        onChanged: (i) => cubit.setMode(
                            i == 0 ? AuthMode.login : AuthMode.register,),
                      ),
                      const SizedBox(height: 18),
                      if (!isLogin) ...[
                        TextField(
                          controller: _name,
                          enabled: !busy,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          autofillHints: const [AutofillHints.name],
                          decoration: appInput('Nom complet',
                              errorText: state.fieldError('name'),),
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextField(
                        controller: _email,
                        enabled: !busy,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        decoration: appInput('E-mail',
                            errorText: state.fieldError('email'),),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _password,
                        enabled: !busy,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(cubit),
                        autofillHints: [
                          isLogin
                              ? AutofillHints.password
                              : AutofillHints.newPassword,
                        ],
                        decoration: appInput(
                          'Mot de passe',
                          errorText: state.fieldError('password'),
                        ).copyWith(
                          suffixIcon: IconButton(
                            tooltip: _obscure ? 'Afficher' : 'Masquer',
                            icon: Icon(_obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                        ),
                      ),
                      if (state.generalError != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          state.generalError!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: busy ? null : () => _submit(cubit),
                        child: busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2.5),
                              )
                            : Text(
                                isLogin ? 'Se connecter' : 'Créer mon compte',),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'L\'inscription crée un compte étudiant.\n'
                        'Les comptes enseignant sont créés par invitation.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                          height: 1.5,
                        ),
                      ),
                      if (useFakeData) ...[
                        const SizedBox(height: 16),
                        const Text(
                          'Démo : teacher@demo.com ou student@demo.com\n'
                          'mot de passe : password123',
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(fontSize: 12, color: AppColors.muted),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.paddingOf(context).top + 40,
        24,
        32,
      ),
      decoration: const BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(26),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x260F2F33),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child:
                const Icon(Icons.quiz_rounded, size: 44, color: AppColors.ink),
          ),
          const SizedBox(height: 10),
          const Text(
            'QuizArena',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Les quiz de ta classe,\ncorrigés en direct.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: AppColors.muted, height: 1.4),
          ),
        ],
      ),
    );
  }
}
