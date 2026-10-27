import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/engine/rules.dart';
import 'package:damier/core/puzzles/puzzle_goal.dart';
import 'package:damier/core/variants/five_rules.dart';

/// Répond à une seule question : « `side` peut-il atteindre l'objectif quoi
/// que joue l'adversaire, en au plus `depth` demi-coups ? »
///
/// Recherche exacte (pas d'évaluation approximative). Quand la profondeur est
/// épuisée mais qu'une prise est en attente, la recherche se prolonge (au plus
/// [maxExtension] demi-coups) pour ne jamais juger une position en pleine prise.
class PuzzleSolver {
  PuzzleSolver({this.maxExtension = 6, this.nodeLimit = 5000000});

  final int maxExtension;

  /// Garde-fou : au-delà, la recherche s'arrête avec une erreur.
  final int nodeLimit;

  final GameRules _rules = const FiveRules();
  int _nodes = 0;

  int get nodesVisited => _nodes;

  bool canForce(GameState state, Player side, PuzzleGoal goal, int depth) {
    _nodes = 0;
    return _force(state, side, goal, depth, 0);
  }

  bool _force(GameState s, Player side, PuzzleGoal goal, int depth, int extra) {
    if (++_nodes > nodeLimit) {
      throw StateError('Recherche trop longue (plus de $nodeLimit positions)');
    }
    if (s.result != null) return goal.isReached(s, side);
    if (depth <= 0 && (!s.legalMoves.first.isCapture || extra >= maxExtension)) {
      return goal.isReached(s, side);
    }

    final extending = depth <= 0;
    final nextDepth = depth - 1;
    final nextExtra = extending ? extra + 1 : extra;

    if (s.turn == side) {
      for (final move in s.legalMoves) {
        if (_force(_rules.apply(s, move), side, goal, nextDepth, nextExtra)) {
          return true;
        }
      }
      return false;
    }
    for (final move in s.legalMoves) {
      if (!_force(_rules.apply(s, move), side, goal, nextDepth, nextExtra)) {
        return false;
      }
    }
    return true;
  }
}
