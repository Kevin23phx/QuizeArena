import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quizarena/core/di/service_locator.dart';
import '../../domain/repositories/attempt_repository.dart';
import '../cubit/attempt_cubit.dart';

class AttemptStartPage extends StatelessWidget {
  const AttemptStartPage({super.key, required this.quizId});
  final String quizId;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => AttemptCubit(sl<AttemptRepository>(), '')..start(quizId),
        child: BlocListener<AttemptCubit, AttemptState>(
          listenWhen: (previous, current) =>
              previous.loading && !current.loading && current.attempt != null,
          listener: (context, state) =>
              context.pushReplacement('/attempts/${state.attempt!.id}'),
          child: BlocBuilder<AttemptCubit, AttemptState>(
            builder: (context, state) => Scaffold(
              appBar: AppBar(title: const Text('Préparation du quiz')),
              body: Center(
                child: state.failure != null
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              state.failure!.message,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: () =>
                                  context.read<AttemptCubit>().start(quizId),
                              child: const Text('Réessayer'),
                            ),
                          ],
                        ),
                      )
                    : const CircularProgressIndicator(),
              ),
            ),
          ),
        ),
      );
}
