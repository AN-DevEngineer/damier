import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/player.dart';

/// Ce que le joueur doit obtenir pour réussir un puzzle.
sealed class PuzzleGoal {
  const PuzzleGoal();

  /// Vrai si `side` a atteint l'objectif dans cette position.
  bool isReached(GameState state, Player side);

  String get description;
}

/// Gagner la partie (catégorie « Gagner la partie »).
final class WinGoal extends PuzzleGoal {
  const WinGoal();

  @override
  bool isReached(GameState state, Player side) => state.result?.winner == side;

  @override
  String get description => 'Gagnez la partie';
}

/// Avoir au moins [pieces] pièces de plus que l'adversaire
/// (catégorie « Dominer le jeu »).
final class AdvantageGoal extends PuzzleGoal {
  const AdvantageGoal(this.pieces);

  final int pieces;

  @override
  bool isReached(GameState state, Player side) {
    final result = state.result;
    if (result != null) return result.winner == side;
    final lead = state.board.count(side) - state.board.count(side.opponent);
    return lead >= pieces;
  }

  @override
  String get description => 'Prenez un avantage d’au moins $pieces pièces';
}
