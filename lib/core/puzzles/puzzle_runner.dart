import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/rules.dart';
import 'package:damier/core/puzzles/notation.dart';
import 'package:damier/core/puzzles/puzzle.dart';
import 'package:damier/core/variants/five_rules.dart';

/// Rejoue un puzzle avec les VRAIES règles du 5×5 : aucune règle n'est
/// dupliquée ici.
class PuzzleRunner {
  const PuzzleRunner._();

  static const GameRules rules = FiveRules();

  /// Position après le schéma de départ et les coups d'amorce.
  static GameState initialState(Puzzle puzzle) {
    var state = rules.stateFor(
      Notation.boardFromDiagram(puzzle.diagram),
      puzzle.turn,
    );
    for (final text in puzzle.history) {
      state = play(state, text, puzzleId: puzzle.id);
    }
    return state;
  }

  /// Joue le coup écrit en notation. Lève une [StateError] s'il est illégal.
  static GameState play(GameState state, String text, {String puzzleId = ''}) {
    final move = Notation.findMove(state.legalMoves, text);
    if (move == null) {
      final where = puzzleId.isEmpty ? '' : ' dans $puzzleId';
      throw StateError('Coup illégal ($text)$where');
    }
    return rules.apply(state, move);
  }
}
