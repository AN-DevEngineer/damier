import 'dart:math';

import 'package:damier/core/ai/ai_player.dart';
import 'package:damier/core/ai/evaluators/three_evaluator.dart';
import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/move.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/engine/rules.dart';
import 'package:damier/core/variants/three_rules.dart';

/// Comportement d'un niveau pendant UNE phase du 3x3 (pose ou déplacement).
///
/// Ordre de décision de l'IA à chaque coup :
/// 1. victoire immédiate possible -> elle la prend avec la probabilité [winChance] ;
/// 2. niveau [perfect] -> recherche complète, avec des erreurs plausibles ;
/// 3. menace adverse (l'adversaire gagnerait au coup suivant) -> elle la bloque
///    avec la probabilité [blockChance] ;
/// 4. avec la probabilité [randomChance] elle joue au hasard, sinon elle choisit
///    le meilleur coup selon [lookahead].
class PhaseProfile {
  const PhaseProfile({
    this.winChance = 1.0,
    this.blockChance = 0.0,
    this.randomChance = 0.0,
    this.lookahead = 1,
    this.perfect = false,
    this.errorChance = 0.0,
  });

  /// Probabilité de jouer une victoire immédiate quand elle existe.
  final double winChance;

  /// Probabilité de bloquer une menace adverse quand il y en a une.
  final double blockChance;

  /// Probabilité de jouer au hasard (parmi les coups autorisés).
  final double randomChance;

  /// 1 : ne regarde que ce que le coup construit pour elle (ses lignes), sans
  /// s'occuper de l'adversaire. 2 ou plus : vraie recherche (voit les réponses).
  final int lookahead;

  /// Recherche complète (jeu parfait).
  final bool perfect;

  /// Pour un niveau parfait : probabilité de jouer le meilleur coup suivant
  /// au lieu du meilleur coup (une erreur plausible, jamais une gaffe immédiate).
  final double errorChance;
}

/// Réglages d'un niveau du 3x3.
class ThreeProfile {
  const ThreeProfile({
    required this.placement,
    required this.movement,
    this.perfectDepth = 9,
    this.timeLimit = const Duration(milliseconds: 1800),
  });

  final PhaseProfile placement;
  final PhaseProfile movement;

  /// Profondeur (en demi-coups) du jeu parfait.
  final int perfectDepth;

  /// Temps maximal de réflexion du jeu parfait.
  final Duration timeLimit;

  /// Facile : bloque les menaces à la pose, puis joue surtout au hasard
  /// (parfois un coup réfléchi). Ne gagne pas toujours quand il le pourrait.
  static const easy = ThreeProfile(
    placement: PhaseProfile(
      winChance: 0.6,
      blockChance: 1.0,
      randomChance: 1.0,
    ),
    movement: PhaseProfile(
      winChance: 0.6,
      randomChance: 0.8,
      lookahead: 2,
    ),
  );

  /// Moyen : joue pour gagner (prend toute victoire visible, construit ses
  /// lignes), mais ne bloque vos menaces qu'une fois sur deux environ.
  static const medium = ThreeProfile(
    placement: PhaseProfile(blockChance: 0.5, randomChance: 0.12),
    movement: PhaseProfile(blockChance: 0.5, randomChance: 0.12),
  );

  /// Difficile : jeu parfait, avec de rares erreurs plausibles.
  static const hard = ThreeProfile(
    placement: PhaseProfile(perfect: true, errorChance: 0.06),
    movement: PhaseProfile(perfect: true, errorChance: 0.06),
  );
}

class _Scored {
  const _Scored(this.move, this.score);

  final Move move;
  final int score;
}

class _TimeUp implements Exception {
  const _TimeUp();
}

/// IA du damier 3x3, pilotée par un [ThreeProfile].
class ThreeAi implements AiPlayer {
  ThreeAi({required this.rules, required this.profile, int? seed})
      : _rng = Random(seed);

  final GameRules rules;
  final ThreeProfile profile;
  final Random _rng;
  final ThreeEvaluator _evaluator = const ThreeEvaluator();

  static const int _win = 100000;
  static const int _inf = 1 << 30;

  late Stopwatch _clock;
  Duration? _limit;
  int _nodes = 0;

  @override
  Move pick(GameState state) {
    final moves = List<Move>.of(state.legalMoves);
    if (moves.length == 1) return moves.first;

    final me = state.turn;
    final phase = moves.first.isPlacement ? profile.placement : profile.movement;

    // 1) Victoire immédiate.
    final wins = [
      for (final m in moves)
        if (rules.apply(state, m).result?.winner == me) m,
    ];
    if (wins.isNotEmpty && _chance(phase.winChance)) {
      return wins[_rng.nextInt(wins.length)];
    }

    // 2) Jeu parfait (avec erreurs plausibles).
    if (phase.perfect) return _pickPerfect(state, moves, phase.errorChance);

    // 3) Menace adverse : bloquer ou non.
    var candidates = moves;
    final safe = [
      for (final m in moves)
        if (!_opponentCanWinNext(rules.apply(state, m))) m,
    ];
    final threatened = safe.isNotEmpty && safe.length < moves.length;
    if (threatened && _chance(phase.blockChance)) candidates = safe;

    // 4) Hasard ou meilleur coup.
    if (_chance(phase.randomChance)) {
      return candidates[_rng.nextInt(candidates.length)];
    }
    return _bestByLookahead(state, candidates, phase.lookahead);
  }

  bool _chance(double p) => p >= 1.0 || (p > 0.0 && _rng.nextDouble() < p);

  /// Vrai si, dans cette position, le joueur au trait peut gagner immédiatement.
  bool _opponentCanWinNext(GameState next) {
    if (next.result != null) return false;
    final opponent = next.turn;
    for (final m in next.legalMoves) {
      if (rules.apply(next, m).result?.winner == opponent) return true;
    }
    return false;
  }

  // ---------------------------------------------------------------------------
  // Niveaux Facile / Moyen : choix d'un coup parmi des candidats
  // ---------------------------------------------------------------------------

  Move _bestByLookahead(GameState state, List<Move> candidates, int lookahead) {
    final me = state.turn;
    final shuffled = List<Move>.of(candidates)..shuffle(_rng);
    _limit = null;
    _nodes = 0;

    var best = shuffled.first;
    var bestScore = -_inf;
    for (final m in shuffled) {
      final child = rules.apply(state, m);
      final score = lookahead <= 1
          ? _attackScore(child, me)
          : -_negamax(child, lookahead - 1, -_inf, _inf, 1);
      if (score > bestScore) {
        bestScore = score;
        best = m;
      }
    }
    return best;
  }

  /// Ce que le coup construit pour `me` : centre et lignes encore ouvertes.
  /// Volontairement aveugle aux lignes de l'adversaire.
  int _attackScore(GameState next, Player me) {
    final board = next.board;
    var score = 0;

    final center = board.atRC(1, 1);
    if (center != null && center.owner == me) score += 15;

    for (final line in ThreeRules.lines) {
      var mine = 0;
      var theirs = 0;
      for (final i in line) {
        final piece = board.atRC(i ~/ 3, i % 3);
        if (piece == null) continue;
        if (piece.owner == me) {
          mine++;
        } else {
          theirs++;
        }
      }
      if (theirs == 0) score += mine * mine * 6;
    }
    return score;
  }

  // ---------------------------------------------------------------------------
  // Niveau Difficile : jeu parfait avec erreurs plausibles
  // ---------------------------------------------------------------------------

  Move _pickPerfect(GameState state, List<Move> moves, double errorChance) {
    moves.shuffle(_rng);
    final scored = _scoreAll(state, moves);

    var bestScore = scored.first.score;
    for (final s in scored) {
      if (s.score > bestScore) bestScore = s.score;
    }
    final best = [
      for (final s in scored)
        if (s.score == bestScore) s.move,
    ];

    if (_chance(errorChance)) {
      // Erreur plausible : le meilleur des coups moins bons, à condition qu'il
      // ne laisse pas l'adversaire gagner tout de suite.
      final worse = [
        for (final s in scored)
          if (s.score < bestScore &&
              !_opponentCanWinNext(rules.apply(state, s.move)))
            s,
      ];
      if (worse.isNotEmpty) {
        var top = worse.first.score;
        for (final s in worse) {
          if (s.score > top) top = s.score;
        }
        final choices = [
          for (final s in worse)
            if (s.score == top) s.move,
        ];
        return choices[_rng.nextInt(choices.length)];
      }
    }
    return best[_rng.nextInt(best.length)];
  }

  /// Note chaque coup à fenêtre complète, en approfondissant progressivement.
  /// Si le temps est écoulé, on garde les notes du dernier niveau terminé.
  List<_Scored> _scoreAll(GameState state, List<Move> moves) {
    _clock = Stopwatch()..start();
    _limit = profile.timeLimit;
    _nodes = 0;

    var result = [for (final m in moves) _Scored(m, 0)];
    for (var depth = 1; depth <= profile.perfectDepth; depth++) {
      try {
        final scored = <_Scored>[];
        for (final m in moves) {
          final child = rules.apply(state, m);
          scored.add(_Scored(m, -_negamax(child, depth - 1, -_inf, _inf, 1)));
        }
        result = scored;
      } on _TimeUp {
        break;
      }
    }
    return result;
  }

  int _negamax(GameState state, int depth, int alpha, int beta, int ply) {
    _nodes++;
    final limit = _limit;
    if (limit != null && (_nodes & 1023) == 0 && _clock.elapsed > limit) {
      throw const _TimeUp();
    }

    final result = state.result;
    if (result != null) {
      if (result.winner == null) return 0;
      return result.winner == state.turn ? _win - ply : -(_win - ply);
    }
    if (depth <= 0) return _evaluator.evaluate(state, state.turn);

    var best = -_inf;
    for (final move in state.legalMoves) {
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
