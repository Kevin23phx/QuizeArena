import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:quizarena/core/config.dart';
import 'package:quizarena/features/auth/data/demo/demo_accounts_store.dart';

import 'data/admin_repository_impl.dart';
import 'data/in_memory_admin_repository.dart';
import 'domain/repositories/admin_repository.dart';
import 'presentation/bloc/role_requests_bloc.dart';
import 'presentation/bloc/users_bloc.dart';

/// Enregistrement DI de l'espace administrateur.
void registerAdminModule(GetIt sl) {
  sl.registerLazySingleton<AdminRepository>(
    () => useFakeData
        ? InMemoryAdminRepository(sl<DemoAccountsStore>())
        : AdminRepositoryImpl(sl<Dio>()),
  );

  sl.registerFactory<RoleRequestsBloc>(
    () => RoleRequestsBloc(sl<AdminRepository>()),
  );
  sl.registerFactory<UsersBloc>(() => UsersBloc(sl<AdminRepository>()));
}
