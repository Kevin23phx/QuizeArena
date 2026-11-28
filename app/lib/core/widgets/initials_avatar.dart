import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Pastille d'initiales (« Aminata S. » -> « AS »).
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.highlight = false});

  final String name;
  final bool highlight;

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final letters = [for (final p in parts.take(2)) p[0].toUpperCase()];
    return letters.isEmpty ? '?' : letters.join();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: highlight ? AppColors.primary : AppColors.primarySoft,
      ),
      child: Text(
        initialsOf(name),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: highlight ? Colors.white : AppColors.primary,
        ),
      ),
    );
  }
}
