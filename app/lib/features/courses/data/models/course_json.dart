import '../../domain/entities/course.dart';

Course courseFromJson(Map<String, dynamic> json) {
  return Course(
    id: json['id'] as String,
    name: json['name'] as String,
    teacherId: json['teacherId'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    description: json['description'] as String?,
    joinCode: json['joinCode'] as String?,
  );
}

CourseMembership membershipFromJson(Map<String, dynamic> json) {
  return CourseMembership(
    courseId: json['courseId'] as String,
    studentId: json['studentId'] as String,
    joinedAt: DateTime.parse(json['joinedAt'] as String),
  );
}

/// Corps de POST /courses : `description` est omise si vide (additionalProperties: false).
Map<String, dynamic> createCourseToJson({
  required String name,
  String? description,
}) {
  return {
    'name': name,
    if (description != null && description.isNotEmpty)
      'description': description,
  };
}
