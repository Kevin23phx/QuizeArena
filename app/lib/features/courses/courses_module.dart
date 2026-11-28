import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import 'data/datasources/course_remote_datasource.dart';
import 'data/repositories/course_repository_impl.dart';
import 'domain/repositories/course_repository.dart';
import 'presentation/cubit/courses_cubit.dart';

void registerCoursesModule(GetIt sl) {
  sl.registerLazySingleton<CourseRepository>(
    () => CourseRepositoryImpl(CourseRemoteDataSource(sl<Dio>())),
  );
  sl.registerFactory(() => CoursesCubit(sl<CourseRepository>()));
}
