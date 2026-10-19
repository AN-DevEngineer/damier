import 'package:damier/app/theme/app_theme.dart';
import 'package:damier/core/engine/game_result.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/features/game/game_config.dart';
import 'package:damier/shared/widgets/app_buttons.dart';
import 'package:flutter/material.dart';

/// Fin de partie : résultat, raison, et deux actions (rejouer / quitter).
class ResultDialog extends StatelessWidget {
  const ResultDialog({
    super.key,
    required this.result,
    required this.config,
    required this.onReplay,
    required this.onQuit,
  });

  final GameResult result;
  final GameConfig config;
  final VoidCallback onReplay;
  final VoidCallback onQuit;

  String get _title {
    final winner = result.winner;
    if (winner == null) return 'Match nul';
    if (config.mode == OpponentMode.computer) {
      return winner == config.humanSide ? 'Victoire !' : 'Défaite';
    }
    return winner == Player.white ? 'Les Blancs gagnent' : 'Les Noirs gagnent';
  }

  String get _reason => switch (result.reason) {
        EndReason.line => 'Trois pions alignés par le centre.',
        EndReason.noPieces => 'Toutes les pièces adverses ont été prises.',
        EndReason.blocked => 'L\'adversaire ne peut plus jouer.',
        EndReason.lastPieces => 'Un pion contre un pion, sans prise possible.',
        EndReason.moveLimit => 'Trop de coups sans progression.',
      };

  Color get _accent {
    final winner = result.winner;
    if (winner == null) return AppColors.ivoryDim;
    if (config.mode == OpponentMode.computer && winner != config.humanSide) {
      return AppColors.ember;
    }
    return AppColors.amber;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _title,
              textAlign: TextAlign.center,
              style: AppText.display.copyWith(fontSize: 32, color: _accent),
            ),
            const SizedBox(height: 10),
            Text(_reason, textAlign: TextAlign.center, style: AppText.caption),
            const SizedBox(height: 26),
            PrimaryButton(label: 'Rejouer', icon: Icons.replay_rounded, onPressed: onReplay),
            const SizedBox(height: 10),
            QuietButton(label: 'Retour à l\'accueil', onPressed: onQuit),
          ],
        ),
      ),
    );
  }
}
