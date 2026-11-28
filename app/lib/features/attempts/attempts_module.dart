import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../quizzes/domain/repositories/quiz_repository.dart';
import 'data/attempt_remote_datasource.dart';
import 'data/attempt_repository_impl.dart';
import 'data/demo/demo_attempts_store.dart';
import 'data/demo/in_memory_attempt_repository.dart';
import 'data/quiz_results_repository_impl.dart';
import 'domain/repositories/attempt_repository.dart';
import 'domain/repositories/quiz_results_repository.dart';
import 'presentation/bloc/attempt_cubit.dart';
import 'presentation/bloc/question_stats_cubit.dart';
import 'presentation/bloc/result_cubit.dart';
import 'presentation/bloc/teacher_results_bloc.dart';

/// Activation des données de démonstration.
const _useFakeData = bool.fromEnvironment('USE_FAKE_DATA');

/// Enregistrement des dépendances de la fonctionnalité Attempts.
void registerAttemptsModule(GetIt sl) {
  // Magasin partagé entre les tentatives, les résultats et le classement.
  sl.registerLazySingleton<DemoAttemptsStore>(
    () => DemoAttemptsStore(sl<QuizRepository>()),
  );

  // Source distante utilisée en mode API.
  sl.registerLazySingleton<AttemptRemoteDataSource>(
    () => AttemptRemoteDataSource(sl<Dio>()),
  );

  // Repository des tentatives.
  sl.registerLazySingleton<AttemptRepository>(
    () => _useFakeData
        ? InMemoryAttemptRepository(sl<DemoAttemptsStore>())
        : AttemptRepositoryImpl(sl<AttemptRemoteDataSource>()),
  );

  // Repository des résultats destinés à l'enseignant.
  sl.registerLazySingleton<QuizResultsRepository>(
    () => _useFakeData
        ? InMemoryQuizResultsRepository(sl<DemoAttemptsStore>())
        : QuizResultsRepositoryImpl(sl<AttemptRemoteDataSource>()),
  );

  // Cubit de passation d'un quiz.
  sl.registerFactoryParam<AttemptCubit, String, void>(
    (quizId, _) => AttemptCubit(
      sl<AttemptRepository>(),
      quizId,
    ),
  );

  // Cubit du résultat personnel.
  sl.registerFactoryParam<ResultCubit, String, void>(
    (quizId, _) => ResultCubit(
      sl<AttemptRepository>(),
      quizId,
    ),
  );

  // Cubit des statistiques par question.
  sl.registerFactoryParam<QuestionStatsCubit, String, void>(
    (quizId, _) => QuestionStatsCubit(
      sl<QuizResultsRepository>(),
      quizId,
    ),
  );

  // BLoC des résultats des étudiants.
  sl.registerFactoryParam<TeacherResultsBloc, String, void>(
    (quizId, _) => TeacherResultsBloc(
      sl<QuizResultsRepository>(),
      quizId: quizId,
    ),
  );
}
