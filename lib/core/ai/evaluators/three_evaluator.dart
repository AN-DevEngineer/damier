import 'package:damier/core/ai/negamax_ai.dart';
import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/variants/three_rules.dart';

/// Évaluation du 3x3 : contrôle du centre, lignes encore ouvertes, mobilité.
class ThreeEvaluator implements Evaluator {
  const ThreeEvaluator();

  @override
  int evaluate(GameState state, Player forPlayer) {
    final board = state.board;
    var score = 0;

    final center = board.atRC(1, 1);
    if (center != null) {
      score += center.owner == forPlayer ? 15 : -15;
    }

    for (final line in ThreeRules.lines) {
      var mine = 0;
      var theirs = 0;
      for (final i in line) {
        final piece = board.atRC(i ~/ 3, i % 3);
        if (piece == null) continue;
        if (piece.owner == forPlayer) {
          mine++;
        } else {
          theirs++;
        }
      }
      if (theirs == 0) score += mine * mine * 6;
      if (mine == 0) score -= theirs * theirs * 6;
    }

    final mobility = state.legalMoves.length;
    score += state.turn == forPlayer ? mobility : -mobility;
    return score;
  }
}
