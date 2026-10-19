import 'dart:math';

import 'package:damier/core/ai/ai_player.dart';
import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/move.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/engine/rules.dart';

/// Évalue une position du point de vue de `forPlayer`
/// (positif = bon pour `forPlayer`).
abstract class Evaluator {
  int evaluate(GameState state, Player forPlayer);
}

class _TimeUp implements Exception {
  const _TimeUp();
}

/// Recherche négamax avec élagage alpha-bêta et approfondissement itératif.
///
/// - On cherche de plus en plus profond jusqu'à `maxDepth` ou la limite de temps ;
///   le dernier niveau terminé donne le coup.
/// - Les prises étant obligatoires, une position où une prise est en attente
///   n'est jamais évaluée telle quelle : on prolonge la recherche.
/// - `blunderChance` : probabilité de jouer un coup au hasard (niveau facile).
class NegamaxAi implements AiPlayer {
  NegamaxAi({
    required this.rules,
    required this.evaluator,
    required this.maxDepth,
    required this.timeLimit,
    this.blunderChance = 0,
    int? seed,
  }) : _rng = Random(seed);

  final GameRules rules;
  final Evaluator evaluator;
  final int maxDepth;
  final Duration timeLimit;
  final double blunderChance;
  final Random _rng;

  static const int _win = 100000;
  static const int _inf = 1 << 30;

  late Stopwatch _clock;
  int _nodes = 0;

  @override
  Move pick(GameState state) {
    final moves = List<Move>.of(state.legalMoves);
    if (moves.length == 1) return moves.first;
    if (blunderChance > 0 && _rng.nextDouble() < blunderChance) {
      return moves[_rng.nextInt(moves.length)];
    }

    // Mélange : à évaluation égale, le coup choisi varie d'une partie à l'autre.
    moves.shuffle(_rng);

    _clock = Stopwatch()..start();
    _nodes = 0;
    var best = moves.first;

    for (var depth = 1; depth <= maxDepth; depth++) {
      try {
        best = _searchRoot(state, moves, depth);
        moves
          ..remove(best)
          ..insert(0, best); // meilleur coup du niveau précédent en premier
      } on _TimeUp {
        break;
      }
    }
    return best;
  }

  Move _searchRoot(GameState state, List<Move> moves, int depth) {
    var alpha = -_inf;
    var bestMove = moves.first;
    for (final move in moves) {
      final child = rules.apply(state, move);
      final score = -_negamax(child, depth - 1, -_inf, -alpha, 1);
      if (score > alpha) {
        alpha = score;
        bestMove = move;
      }
    }
    return bestMove;
  }

  int _negamax(GameState state, int depth, int alpha, int beta, int ply) {
    _nodes++;
    if ((_nodes & 1023) == 0 && _clock.elapsed > timeLimit) {
      throw const _TimeUp();
    }

    final result = state.result;
    if (result != null) {
      if (result.winner == null) return 0;
      return result.winner == state.turn ? _win - ply : -(_win - ply);
    }

    final moves = state.legalMoves;
    final capturePending = moves.first.isCapture;

    if (depth <= 0) {
      final canExtend = capturePending && ply < maxDepth + 6;
      if (!canExtend) return evaluator.evaluate(state, state.turn);
    }

    List<Move> ordered = moves;
    if (capturePending && moves.length > 1) {
      ordered = List<Move>.of(moves)
        ..sort((a, b) => b.captured.length.compareTo(a.captured.length));
    }

    var best = -_inf;
    for (final move in ordered) {
      final score = -_negamax(
        rules.apply(state, move),
        depth - 1,
        -beta,
        -alpha,
        ply + 1,
      );
      if (score > best) best = score;
      if (best > alpha) alpha = best;
      if (alpha >= beta) break;
    }
    return best;
  }
}
