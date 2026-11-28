import 'package:equatable/equatable.dart';

class LeaderboardEntry extends Equatable {
  const LeaderboardEntry({
    required this.rank,
    required this.studentId,
    required this.displayName,
    required this.score,
    required this.isMe,
  });

  final int rank;
  final String studentId;
  final String displayName;
  final int score;
  final bool isMe;

  @override
  List<Object?> get props => [rank, studentId, displayName, score, isMe];
}

/// Classement d'un quiz, calculé par le serveur à partir des résultats
/// enregistrés. `me` est l'entrée de l'étudiant connecté (hors top affiché).
class Leaderboard extends Equatable {
  const Leaderboard({
    required this.quizTitle,
    required this.maxScore,
    required this.entries,
    this.me,
  });

  final String quizTitle;
  final int maxScore;
  final List<LeaderboardEntry> entries;
  final LeaderboardEntry? me;

  /// `me` n'est affiché à part que s'il n'apparaît pas déjà dans `entries`.
  LeaderboardEntry? get meOutsideList {
    final m = me;
    if (m == null) return null;
    return entries.any((e) => e.studentId == m.studentId) ? null : m;
  }

  @override
  List<Object?> get props => [quizTitle, maxScore, entries, me];
}
