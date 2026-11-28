import 'package:dio/dio.dart';

/// Appels HTTP bruts du contrat Courses. Chemins relatifs au préfixe /api/v1.
class CourseRemoteDataSource {
  CourseRemoteDataSource(this._dio);

  final Dio _dio;

  Map<String, dynamic> _data(Response<Map<String, dynamic>> res) =>
      res.data!['data'] as Map<String, dynamic>;

  /// Retourne l'enveloppe { data, meta } pour Paginated.fromEnvelope.
  Future<Map<String, dynamic>> list({
    required int page,
    required int limit,
    String? query,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/courses',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (query != null && query.isNotEmpty) 'q': query,
      },
    );
    return res.data!;
  }

  Future<Map<String, dynamic>> get(String courseId) async =>
      _data(await _dio.get<Map<String, dynamic>>('/courses/$courseId'));

  Future<Map<String, dynamic>> create(Map<String, dynamic> body) async =>
      _data(await _dio.post<Map<String, dynamic>>('/courses', data: body));

  /// 201 (nouvelle adhésion) ou 200 (déjà membre) : les deux sont des succès.
  Future<Map<String, dynamic>> join(String joinCode) async => _data(
        await _dio.post<Map<String, dynamic>>(
          '/courses/join',
          data: {'joinCode': joinCode},
        ),
      );
}
