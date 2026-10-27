import 'dart:math';

import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/move.dart';
import 'package:damier/core/puzzles/notation.dart';
import 'package:damier/core/puzzles/puzzle.dart';
import 'package:damier/core/puzzles/puzzle_runner.dart';
import 'package:damier/core/puzzles/puzzle_solver.dart';

/// Résultat de la vérification d'un puzzle.
class PuzzleReport {
  PuzzleReport(this.puzzleId);

  final String puzzleId;

  /// Problèmes qui rendent le puzzle faux.
  final List<String> errors = [];

  /// Informations (leurres, limites de la preuve).
  final List<String> notes = [];

  bool get isValid => errors.isEmpty;
}

/// Prouve un puzzle avec les vraies règles :
/// - le schéma, l'amorce et chaque coup de l'arbre sont légaux ;
/// - chaque ligne de l'arbre atteint l'objectif ;
/// - (si [verify] est appelé avec `exhaustive`) aucun coup du joueur absent de
///   l'arbre ne force aussi l'objectif.
///
/// Limite : un « leurre » (défense naturelle mais fautive de l'adversaire) n'est
/// pas forcé. Le vérificateur prouve que la ligne marche si l'adversaire tombe
/// dans le piège, pas que le coup de provocation est le seul possible : cela
/// relève de l'idée de l'auteur du puzzle.
class PuzzleVerifier {
  PuzzleVerifier({PuzzleSolver? solver}) : _solver = solver ?? PuzzleSolver();

  final PuzzleSolver _solver;

  PuzzleReport verify(Puzzle puzzle, {bool exhaustive = true}) {
    final report = PuzzleReport(puzzle.id);

    final GameState start;
    try {
      start = PuzzleRunner.initialState(puzzle);
    } catch (e) {
      report.errors.add('Position de départ : $e');
      return report;
    }
    if (start.isOver) {
      report.errors.add('La partie est déjà terminée au départ');
      return report;
    }
    if (start.turn != puzzle.playerSide) {
      report.errors.add(
        'Après l’amorce, le trait est aux ${start.turn.label}, '
        'pas au joueur (${puzzle.playerSide.label})',
      );
      return report;
    }

    _walk(puzzle, puzzle.solution, start, report, exhaustive, '');
    return report;
  }

  void _walk(
    Puzzle puzzle,
    PuzzleNode node,
    GameState state,
    PuzzleReport report,
    bool exhaustive,
    String trail,
  ) {
    final side = puzzle.playerSide;

    switch (node) {
      case PuzzleEnd():
        if (!puzzle.goal.isReached(state, side)) {
          report.errors.add('Objectif non atteint en fin de ligne :$trail');
        }

      case OpponentReply(:final move, :final next):
        if (state.isOver || state.turn == side) {
          report.errors.add('Réponse adverse hors de son tour :$trail');
          return;
        }
        final reply = Notation.findMove(state.legalMoves, move);
        if (reply == null) {
          report.errors.add('Réponse adverse illégale ($move) :$trail');
          return;
        }
        if (state.legalMoves.length > 1) {
          report.notes.add(
            'Leurre : $move parmi ${state.legalMoves.length} réponses possibles '
            '(non forcé) :$trail',
          );
        }
        _walk(puzzle, next, PuzzleRunner.rules.apply(state, reply), report,
            exhaustive, '$trail $move');

      case PlayerTurn(:final options):
        if (state.isOver || state.turn != side) {
          report.errors.add('Ce n’est pas au joueur de jouer :$trail');
          return;
        }
        if (options.isEmpty) {
          report.errors.add('Aucun coup accepté :$trail');
          return;
        }
        final accepted = <Move>[];
        for (final entry in options.entries) {
          final move = Notation.findMove(state.legalMoves, entry.key);
          if (move == null) {
            report.errors.add('Coup illégal (${entry.key}) :$trail');
            continue;
          }
          accepted.add(move);
          _walk(puzzle, entry.value, PuzzleRunner.rules.apply(state, move),
              report, exhaustive, '$trail ${entry.key}');
        }
        if (exhaustive) {
          final depth = _plies(node) - 1;
          for (final move in state.legalMoves) {
            if (accepted.contains(move)) continue;
            final child = PuzzleRunner.rules.apply(state, move);
            if (_solver.canForce(child, side, puzzle.goal, depth)) {
              report.errors.add(
                'Coup non listé qui atteint aussi l’objectif : '
                '${Notation.moveName(move)} :$trail',
              );
            }
          }
        }
    }
  }

  /// Longueur (en demi-coups) de la plus longue ligne de l'arbre.
  int _plies(PuzzleNode node) => switch (node) {
        PuzzleEnd() => 0,
        OpponentReply(:final next) => 1 + _plies(next),
        PlayerTurn(:final options) =>
          1 + options.values.map(_plies).reduce(max),
      };
}
