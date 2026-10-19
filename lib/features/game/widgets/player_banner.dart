import 'package:damier/app/theme/app_theme.dart';
import 'package:damier/app/theme/board_themes.dart';
import 'package:damier/core/engine/piece.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/features/game/widgets/piece_view.dart';
import 'package:flutter/material.dart';

/// Bandeau d'un joueur : pion, nom, nombre de pièces, indicateur « à lui de jouer ».
class PlayerBanner extends StatelessWidget {
  const PlayerBanner({
    super.key,
    required this.player,
    required this.name,
    required this.subtitle,
    required this.pieces,
    required this.kings,
    required this.active,
    required this.thinking,
    required this.theme,
    this.note,
  });

  final Player player;
  final String name;
  final String subtitle;
  final int pieces;
  final int kings;
  final bool active;
  final bool thinking;
  final BoardTheme theme;

  /// Texte libre à droite (ex. « 2 à poser »).
  final String? note;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: active ? AppColors.raised : AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: active ? AppColors.amber : AppColors.outline,
          width: active ? 1.6 : 1,
        ),
      ),
      child: Row(
        children: [
          PieceView(piece: Piece(player), theme: theme, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppText.title.copyWith(fontSize: 16)),
                const SizedBox(height: 2),
                Text(subtitle, style: AppText.caption),
              ],
            ),
          ),
          if (thinking)
            const Padding(
              padding: EdgeInsets.only(right: 10),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: AppColors.amber,
                ),
              ),
            ),
          if (note != null)
            Text(
              note!,
              style: AppText.caption.copyWith(color: AppColors.ivory),
            )
          else ...[
            Text(
              '$pieces',
              style: AppText.display.copyWith(fontSize: 26),
            ),
            if (kings > 0) ...[
              const SizedBox(width: 8),
              const Icon(Icons.workspace_premium_rounded,
                  size: 18, color: AppColors.amber),
              Text(
                '$kings',
                style: AppText.caption.copyWith(color: AppColors.amber),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
