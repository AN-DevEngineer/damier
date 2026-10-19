import 'package:damier/core/ai/negamax_ai.dart';
import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/player.dart';

/// Évaluation du 5x5 : matériel, avancement des pions, centralité des dames,
/// et un léger bonus de mobilité.
class FiveEvaluator implements Evaluator {
  const FiveEvaluator();

  @override
  int evaluate(GameState state, Player forPlayer) {
    final board = state.board;
    final mid = (board.size - 1) / 2;
    var score = 0;

    for (final placed in board.allPieces) {
      final piece = placed.piece;
      final sign = piece.owner == forPlayer ? 1 : -1;
      int value;
      if (piece.isKing) {
        final distance = ((placed.position.row - mid).abs() +
                (placed.position.col - mid).abs())
            .round();
        value = 330 + (4 - distance) * 4;
      } else {
        final advance = piece.owner == Player.white
            ? placed.position.row
            : board.size - 1 - placed.position.row;
        value = 100 + advance * 10;
      }
      score += sign * value;
    }

    final mobility = state.legalMoves.length * 2;
    score += state.turn == forPlayer ? mobility : -mobility;
    return score;
  }
}
