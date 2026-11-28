import '../domain/entities/leaderboard.dart';

LeaderboardEntry leaderboardEntryFromJson(Map<String, dynamic> json) {
  return LeaderboardEntry(
    rank: json['rank'] as int,
    studentId: json['studentId'] as String,
    displayName: json['displayName'] as String,
    score: json['score'] as int,
    isMe: json['isMe'] as bool? ?? false,
  );
}

/// { quizTitle, maxScore, entries: [...], me: entry | null }
Leaderboard leaderboardFromJson(Map<String, dynamic> json) {
  final me = json['me'] as Map<String, dynamic>?;
  return Leaderboard(
    quizTitle: json['quizTitle'] as String? ?? 'Quiz',
    maxScore: json['maxScore'] as int,
    entries: [
      for (final e in json['entries'] as List<dynamic>)
        leaderboardEntryFromJson(e as Map<String, dynamic>),
    ],
    me: me == null ? null : leaderboardEntryFromJson(me),
  );
}
