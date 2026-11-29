import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import 'data/datasources/admin_remote_datasource.dart';
import 'data/repositories/admin_repository_impl.dart';
import 'domain/repositories/admin_repository.dart';
import 'presentation/cubit/admin_cubit.dart';

void registerAdminModule(GetIt sl) {
  sl.registerLazySingleton<AdminRepository>(
    () => AdminRepositoryImpl(AdminRemoteDataSource(sl<Dio>())),
  );
  sl.registerFactory(() => AdminCubit(sl<AdminRepository>()));
}
