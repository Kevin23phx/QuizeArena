import 'package:flutter_test/flutter_test.dart';
import 'package:quizarena/core/error/failure.dart';
import 'package:quizarena/core/error/result.dart';
import 'package:quizarena/core/network/paginated.dart';
import 'package:quizarena/core/storage/token_storage.dart';
import 'package:quizarena/core/widgets/state_view.dart';
import 'package:quizarena/features/courses/data/repositories/in_memory_course_repository.dart';
import 'package:quizarena/features/courses/domain/course_cache.dart';
import 'package:quizarena/features/courses/domain/entities/course.dart';
import 'package:quizarena/features/courses/presentation/bloc/courses_bloc.dart';

/// Repository qui peut tomber en panne, pour simuler le mode hors ligne.
class _Flaky extends InMemoryCourseRepository {
  _Flaky() : super(() => UserRole.teacher);

  bool offline = false;

  @override
  Future<Result<Paginated<Course>>> listCourses({
    required int page,
    required int limit,
    String? query,
  }) async {
    if (offline) return const Err(NetworkFailure());
    return super.listCourses(page: page, limit: limit, query: query);
  }
}

Future<void> settle(CoursesBloc b) => b.stream.firstWhere(
      (s) => !s.stale && s.status != ViewStatus.loading,
    );

void main() {
  late _Flaky repo;
  late InMemoryCourseCache cache;

  setUp(() {
    repo = _Flaky();
    cache = InMemoryCourseCache();
  });

  test('premier chargement sans cache : loading puis contenu, cache rempli',
      () async {
    final bloc = CoursesBloc(repo, cache: cache)..add(const CoursesStarted());
    await settle(bloc);
    expect(bloc.state.courses.length, 2);
    expect(cache.read()!.length, 2);
    await bloc.close();
  });

  test(
      'CACHE PUIS RÉSEAU : le cache s\'affiche immédiatement, puis le réseau '
      'le remplace', () async {
    final warm = CoursesBloc(repo, cache: cache)..add(const CoursesStarted());
    await settle(warm);
    await warm.close();

    final bloc = CoursesBloc(repo, cache: cache);
    final states = <CoursesState>[];
    final sub = bloc.stream.listen(states.add);
    bloc.add(const CoursesStarted());
    await settle(bloc);

    // 1er état : contenu issu du cache, marqué périmé, AVANT la réponse réseau.
    expect(states.first.status, ViewStatus.content);
    expect(states.first.stale, isTrue);
    expect(states.first.courses.length, 2);
    // dernier état : données fraîches.
    expect(states.last.stale, isFalse);
    await sub.cancel();
    await bloc.close();
  });

  test('HORS LIGNE : le cache reste affiché (pas d\'écran d\'erreur)',
      () async {
    cache.write(const []);
    final warm = CoursesBloc(repo, cache: cache)..add(const CoursesStarted());
    await settle(warm);
    await warm.close();

    repo.offline = true;
    final bloc = CoursesBloc(repo, cache: cache)..add(const CoursesStarted());
    await bloc.stream.firstWhere((s) => s.failure != null);
    expect(bloc.state.status, ViewStatus.content);
    expect(bloc.state.stale, isTrue);
    expect(bloc.state.courses.length, 2);
    expect(bloc.state.failure, isA<NetworkFailure>());
    await bloc.close();
  });

  test('hors ligne SANS cache : erreur avec reprise', () async {
    repo.offline = true;
    final bloc = CoursesBloc(repo, cache: cache)..add(const CoursesStarted());
    await bloc.stream.firstWhere((s) => s.status == ViewStatus.error);
    expect(bloc.state.failure, isA<NetworkFailure>());
    await bloc.close();
  });

  test('retour en ligne : un rafraîchissement remplace le cache périmé',
      () async {
    final warm = CoursesBloc(repo, cache: cache)..add(const CoursesStarted());
    await settle(warm);
    await warm.close();

    repo.offline = true;
    final bloc = CoursesBloc(repo, cache: cache)..add(const CoursesStarted());
    await bloc.stream.firstWhere((s) => s.failure != null);

    repo.offline = false;
    bloc.add(const CoursesRefreshed());
    await settle(bloc);
    expect(bloc.state.stale, isFalse);
    expect(bloc.state.failure, isNull);
    await bloc.close();
  });

  test('la recherche ne lit ni n\'écrase le cache', () async {
    final warm = CoursesBloc(repo, cache: cache)..add(const CoursesStarted());
    await settle(warm);
    await warm.close();
    final snapshot = cache.read()!.length;

    final bloc = CoursesBloc(repo, cache: cache)
      ..add(const CoursesSearchChanged('Bases'));
    await bloc.stream.firstWhere(
      (s) => s.status == ViewStatus.content && s.courses.length == 1,
    );
    expect(bloc.state.stale, isFalse);
    expect(cache.read()!.length, snapshot);
    await bloc.close();
  });

  test('cache vidé à la déconnexion : plus aucune donnée', () {
    cache.write(const []);
    cache.clear();
    expect(cache.read(), isNull);
  });
}
