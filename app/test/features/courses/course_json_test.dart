import 'package:flutter_test/flutter_test.dart';
import 'package:quizarena/core/network/paginated.dart';
import 'package:quizarena/features/courses/data/models/course_json.dart';

void main() {
  test('courseFromJson : joinCode absent pour un étudiant', () {
    final c = courseFromJson({
      'id': 'c1',
      'name': 'Maths',
      'teacherId': 't1',
      'createdAt': '2026-09-01T10:00:00Z',
    });
    expect(c.joinCode, isNull);
    expect(c.description, isNull);
  });

  test('enveloppe { data, meta } => Paginated', () {
    final p = Paginated.fromEnvelope({
      'data': [
        {
          'id': 'c1',
          'name': 'Maths',
          'teacherId': 't1',
          'createdAt': '2026-09-01T10:00:00Z',
          'joinCode': 'ABC123',
        }
      ],
      'meta': {'page': 1, 'limit': 20, 'total': 1},
    }, courseFromJson,);
    expect(p.items.single.joinCode, 'ABC123');
    expect(p.hasMore, isFalse);
  });

  test('createCourseToJson omet une description vide', () {
    expect(createCourseToJson(name: 'A', description: ''), {'name': 'A'});
    expect(createCourseToJson(name: 'A', description: 'x'),
        {'name': 'A', 'description': 'x'},);
  });
}
