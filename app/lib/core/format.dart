/// Format court jj/MM HH:mm, en heure locale.
/// Affichage uniquement : le serveur reste l'autorité pour les dates.
String formatDateTime(DateTime value) {
  final d = value.toLocal();

  String two(int n) => n.toString().padLeft(2, '0');

  return '${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
}

/// Formate un temps restant au format mm:ss ou hh:mm:ss.
String formatClock(Duration duration) {
  final seconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;

  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  final remainingSeconds = seconds % 60;

  String two(int n) => n.toString().padLeft(2, '0');

  if (hours > 0) {
    return '${two(hours)}:${two(minutes)}:${two(remainingSeconds)}';
  }

  return '${two(minutes)}:${two(remainingSeconds)}';
}

/// Formate une durée exprimée en secondes.
String formatDuration(int seconds) {
  return formatClock(Duration(seconds: seconds));
}

/// Formate une note moyenne.
String formatScore(double score) {
  return score == score.roundToDouble()
      ? score.toStringAsFixed(0)
      : score.toStringAsFixed(1);
}