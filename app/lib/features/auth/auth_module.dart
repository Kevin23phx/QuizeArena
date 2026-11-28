import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:quizarena/core/config.dart';
import 'package:quizarena/core/session/session_cubit.dart';
import 'package:quizarena/core/storage/token_storage.dart';

import 'data/account_repository_impl.dart';
import 'data/auth_remote_datasource.dart';
import 'data/auth_repository_impl.dart';
import 'data/demo/demo_accounts_store.dart';
import 'data/in_memory_auth_repository.dart';
import 'domain/repositories/account_repository.dart';
import 'domain/repositories/auth_repository.dart';
import 'presentation/bloc/account_cubit.dart';
import 'presentation/bloc/auth_cubit.dart';

/// Enregistrement DI de la feature `auth`.
void registerAuthModule(GetIt sl) {
  // Comptes de démonstration, partagés avec l'espace admin (inutilisés sinon).
  sl.registerLazySingleton<DemoAccountsStore>(() => DemoAccountsStore(() {
        final s = sl<SessionCubit>().state;
        return s is SessionAuthenticated ? s.role : null;
      }));

  sl.registerLazySingleton<InMemoryAuthRepository>(
    () => InMemoryAuthRepository(sl<TokenStorage>(), sl<DemoAccountsStore>()),
  );

  sl.registerLazySingleton<AuthRepository>(
    () => useFakeData
        ? sl<InMemoryAuthRepository>()
        : AuthRepositoryImpl(AuthRemoteDataSource(sl<Dio>()), sl<TokenStorage>()),
  );

  sl.registerLazySingleton<AccountRepository>(
    () => useFakeData
        ? sl<InMemoryAuthRepository>()
        : AccountRepositoryImpl(sl<Dio>()),
  );

  sl.registerFactory<AuthCubit>(
    () => AuthCubit(sl<AuthRepository>(), sl<SessionCubit>()),
  );
  sl.registerFactory<AccountCubit>(
    () => AccountCubit(sl<AccountRepository>(), sl<SessionCubit>()),
  );
}
