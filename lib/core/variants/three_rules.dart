import 'package:damier/core/engine/board.dart';
import 'package:damier/core/engine/game_result.dart';
import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/move.dart';
import 'package:damier/core/engine/piece.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/engine/position.dart';
import 'package:damier/core/engine/rules.dart';

/// Damier 3x3.
///
/// - Chaque joueur a 3 pions. Les blancs commencent.
/// - Phase 1 : on pose un pion à tour de rôle (6 poses au total).
/// - Phase 2 : on déplace un pion d'une case vers une case vide voisine
///   (en ligne droite ; les diagonales n'existent qu'entre le centre et les coins).
/// - Victoire : 3 pions alignés sur une ligne qui passe par le centre,
///   ou adversaire bloqué.
/// - Nulle : [moveLimit] déplacements sans vainqueur.
class ThreeRules extends GameRules {
  const ThreeRules();

  static const int piecesPerPlayer = 3;
  static const int moveLimit = 40;

  /// Les 4 lignes gagnantes (toutes passent par le centre, index 4).
  static const List<List<int>> lines = [
    [0, 4, 8],
    [2, 4, 6],
    [1, 4, 7],
    [3, 4, 5],
  ];

  static final List<List<int>> _neighbors = _buildNeighbors();

  static List<List<int>> _buildNeighbors() {
    final result = List.generate(9, (_) => <int>[]);
    for (var i = 0; i < 9; i++) {
      final r = i ~/ 3;
      final c = i % 3;
      for (var dr = -1; dr <= 1; dr++) {
        for (var dc = -1; dc <= 1; dc++) {
          if (dr == 0 && dc == 0) continue;
          final nr = r + dr;
          final nc = c + dc;
          if (nr < 0 || nr > 2 || nc < 0 || nc > 2) continue;
          final diagonal = dr != 0 && dc != 0;
          if (diagonal) {
            final touchesCenter = (r == 1 && c == 1) || (nr == 1 && nc == 1);
            if (!touchesCenter) continue;
          }
          result[i].add(nr * 3 + nc);
        }
      }
    }
    return result;
  }

  @override
  int get boardSize => 3;

  @override
  GameState initialState() => stateFor(Board.empty(3), Player.white);

  @override
  GameState stateFor(Board board, Player turn, {int quietPlies = 0}) {
    return GameState(
      board: board,
      turn: turn,
      legalMoves: _movesFor(board, turn),
      quietPlies: quietPlies,
    );
  }

  bool isPlacementPhase(Board board) =>
      board.pieceCount < piecesPerPlayer * 2;

  List<Move> _movesFor(Board board, Player player) {
    final moves = <Move>[];
    if (isPlacementPhase(board)) {
      for (var i = 0; i < 9; i++) {
        final pos = Position(i ~/ 3, i % 3);
        if (board.isEmpty(pos)) moves.add(Move.placement(player, pos));
      }
    } else {
      for (final placed in board.piecesOf(player)) {
        final i = board.indexOf(placed.position);
        for (final n in _neighbors[i]) {
          final to = Position(n ~/ 3, n % 3);
          if (board.isEmpty(to)) {
            moves.add(Move(player: player, path: [placed.position, to]));
          }
        }
      }
    }
    return moves;
  }

  bool hasLine(Board board, Player player) {
    for (final line in lines) {
      var all = true;
      for (final i in line) {
        final piece = board.atRC(i ~/ 3, i % 3);
        if (piece == null || piece.owner != player) {
          all = false;
          break;
        }
      }
      if (all) return true;
    }
    return false;
  }

  @override
  GameState apply(GameState state, Move move) {
    final player = move.player;
    final board = state.board.update((cells) {
      if (!move.isPlacement) {
        cells[state.board.indexOf(move.from)] = null;
      }
      cells[state.board.indexOf(move.to)] = Piece(player);
    });

    final next = player.opponent;
    final ply = state.ply + 1;
    final quiet = move.isPlacement ? 0 : state.quietPlies + 1;

    GameState finished(GameResult result) => GameState(
          board: board,
          turn: next,
          legalMoves: const [],
          result: result,
          quietPlies: quiet,
          ply: ply,
        );

    if (hasLine(board, player)) {
      return finished(GameResult(winner: player, reason: EndReason.line));
    }

    final legal = _movesFor(board, next);
    if (legal.isEmpty) {
      return finished(GameResult(winner: player, reason: EndReason.blocked));
    }
    if (quiet >= moveLimit) {
      return finished(const GameResult.draw(EndReason.moveLimit));
    }

    return GameState(
      board: board,
      turn: next,
      legalMoves: legal,
      quietPlies: quiet,
      ply: ply,
    );
  }
}
