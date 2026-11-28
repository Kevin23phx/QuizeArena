import 'package:equatable/equatable.dart';

class Course extends Equatable {
  const Course({
    required this.id,
    required this.name,
    required this.description,
    required this.teacherId,
    required this.createdAt,
    this.joinCode,
  });

  final String id;
  final String name;
  final String description;
  final String teacherId;
  final DateTime createdAt;
  final String? joinCode;

  Course copyWith({String? name, String? description}) => Course(
        id: id,
        name: name ?? this.name,
        description: description ?? this.description,
        teacherId: teacherId,
        createdAt: createdAt,
        joinCode: joinCode,
      );

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        teacherId,
        createdAt,
        joinCode,
      ];
}
