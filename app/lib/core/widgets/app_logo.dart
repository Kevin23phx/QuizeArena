import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Logo QuizArena : pastille jaune avec l'icône quiz, et le nom en dessous.
/// Partagé par l'écran de démarrage et l'écran de connexion.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 84,
    this.nameColor = AppColors.ink,
    this.nameSize = 30,
  });

  /// Côté de la pastille ; l'icône et les rayons s'adaptent.
  final double size;
  final Color nameColor;
  final double nameSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'QuizArena',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(size * 0.31),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x260F2F33),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                Icons.quiz_rounded,
                size: size * 0.52,
                color: AppColors.ink,
              ),
            ),
            SizedBox(height: size * 0.14),
            Text(
              'QuizArena',
              style: TextStyle(
                fontSize: nameSize,
                fontWeight: FontWeight.w800,
                color: nameColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
