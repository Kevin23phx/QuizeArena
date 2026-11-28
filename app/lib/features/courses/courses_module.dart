import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../../core/session/session_cubit.dart';
import 'data/datasources/course_remote_datasource.dart';
import 'data/repositories/course_repository_impl.dart';
import 'data/repositories/in_memory_course_repository.dart';
import 'domain/course_cache.dart';
import 'domain/repositories/course_repository.dart';
import 'presentation/bloc/courses_bloc.dart';
import 'presentation/bloc/join_course_cubit.dart';
import 'presentation/bloc/course_detail_cubit.dart';
import 'presentation/bloc/create_course_cubit.dart';

/// Données de démonstration, sans API.
/// Activation : flutter run --dart-define=USE_FAKE_DATA=true
const _useFakeData = bool.fromEnvironment('USE_FAKE_DATA');

/// Enregistrement des dépendances de la fonctionnalité Courses.
void registerCoursesModule(GetIt sl) {
  // Cache partagé pendant l'exécution de l'application.
  sl.registerLazySingleton<CourseCache>(
    () => InMemoryCourseCache(),
  );

  // Source de données distante.
  sl.registerLazySingleton<CourseRemoteDataSource>(
    () => CourseRemoteDataSource(sl<Dio>()),
  );

  // Repository : données de démonstration ou API réelle.
  sl.registerLazySingleton<CourseRepository>(
    () => _useFakeData
        ? InMemoryCourseRepository(() {
            final session = sl<SessionCubit>().state;

            return session is SessionAuthenticated ? session.role : null;
          })
        : CourseRepositoryImpl(sl<CourseRemoteDataSource>()),
  );

  // BLoC : une nouvelle instance pour chaque écran.
  sl.registerFactory<CoursesBloc>(
    () => CoursesBloc(
      sl<CourseRepository>(),
      cache: sl<CourseCache>(),
    ),
  );
  // Cubit permettant à un étudiant de rejoindre un cours.
  sl.registerFactory<JoinCourseCubit>(
    () => JoinCourseCubit(sl<CourseRepository>()),
  );
  // Cubit chargé d'afficher les détails d'un cours.
  sl.registerFactoryParam<CourseDetailCubit, String, void>(
    (courseId, _) => CourseDetailCubit(
      sl<CourseRepository>(),
      courseId,
    ),
  );
  // Cubit permettant de créer un nouveau cours.
  sl.registerFactory<CreateCourseCubit>(
    () => CreateCourseCubit(sl<CourseRepository>()),
  );
}
