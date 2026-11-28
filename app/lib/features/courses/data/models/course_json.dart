import '../../domain/entities/course.dart';

Course courseFromJson(Map<String, dynamic> json) => Course(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      teacherId: json['teacherId'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      joinCode: json['joinCode'] as String?,
    );
