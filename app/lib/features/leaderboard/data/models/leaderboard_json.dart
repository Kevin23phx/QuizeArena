import '../../domain/entities/leaderboard_entry.dart';

LeaderboardEntry leaderboardEntryFromJson(Map<String, dynamic> json) =>
    LeaderboardEntry(
      rank: json['rank'] as int,
      studentId: json['studentId'] as String,
      studentName: json['studentName'] as String,
      score: json['score'] as int,
      totalPoints: json['totalPoints'] as int,
    );
