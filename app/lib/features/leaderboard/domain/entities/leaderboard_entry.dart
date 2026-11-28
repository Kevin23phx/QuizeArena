import 'package:equatable/equatable.dart';

class LeaderboardEntry extends Equatable {
  const LeaderboardEntry({
    required this.rank,
    required this.studentId,
    required this.studentName,
    required this.score,
    required this.totalPoints,
  });
  final int rank;
  final String studentId;
  final String studentName;
  final int score;
  final int totalPoints;
  @override
  List<Object?> get props => [rank, studentId, studentName, score, totalPoints];
}
