import 'package:damier/core/engine/board.dart';
import 'package:damier/core/engine/game_result.dart';
import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/move.dart';
import 'package:damier/core/engine/piece.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/engine/position.dart';
import 'package:damier/core/engine/rules.dart';

class _Capture {
  final Position captured;
  final Position landing;
  const _Capture(this.captured, this.landing);
}

/// Damier 5x5, 12 pions par camp, case centrale vide.
///
/// - Pion : avance d'une case tout droit ou latéralement (jamais en arrière).
///   Il prend en sautant un adversaire (devant ou sur le côté).
/// - Dame : se déplace orthogonalement sur n'importe quelle distance.
///   Elle prend à distance et peut se poser sur n'importe quelle case libre
///   derrière la pièce prise.
/// - Prise OBLIGATOIRE, mais pas la prise maximale : le joueur choisit parmi
///   toutes les prises possibles (y compris une prise simple plutôt qu'une rafle).
///   En revanche une rafle commencée doit être terminée avec le même pion.
/// - Les pièces prises ne quittent le plateau qu'à la fin du coup : on ne peut
///   ni les sauter deux fois, ni passer dessus, ni s'y poser.
/// - Un pion qui atteint la dernière rangée devient dame immédiatement, même
///   au milieu d'une rafle : il poursuit alors comme dame et choisit sa case
///   d'arrivée.
/// - Un joueur qui n'a plus qu'un pion le voit promu en dame.
/// - Fin : plus de pièce, adversaire bloqué, ou 1 contre 1 sans prise (nulle).
///   Nulle aussi après [quietLimit] coups de dames sans prise.
class FiveRules extends GameRules {
  const FiveRules();

  static const int size = 5;
  static const int quietLimit = 40;

  static const List<List<int>> _dirs = [
    [-1, 0],
    [1, 0],
    [0, -1],
    [0, 1],
  ];

  @override
  int get boardSize => size;

  int promotionRow(Player player) => player == Player.white ? size - 1 : 0;

  @override
  GameState initialState() {
    final board = Board.empty(size).update((cells) {
      for (var i = 0; i < size * size; i++) {
        if (i < 12) {
          cells[i] = const Piece(Player.white);
        } else if (i > 12) {
          cells[i] = const Piece(Player.black);
        }
      }
    });
    return stateFor(board, Player.white);
  }

  @override
  GameState stateFor(Board board, Player turn, {int quietPlies = 0}) {
    return GameState(
      board: board,
      turn: turn,
      legalMoves: _generate(board, turn),
      quietPlies: quietPlies,
    );
  }

  // ---------------------------------------------------------------------------
  // Génération des coups
  // ---------------------------------------------------------------------------

  List<Move> _generate(Board board, Player player) {
    final pieces = board.piecesOf(player).toList();

    final captures = <Move>[];
    for (final placed in pieces) {
      _collectChains(
        board: board,
        player: player,
        current: placed.position,
        piece: placed.piece,
        path: [placed.position],
        taken: [],
        out: captures,
      );
    }
    if (captures.isNotEmpty) return captures; // prise obligatoire

    final moves = <Move>[];
    for (final placed in pieces) {
      _collectSimple(board, player, placed, moves);
    }
    return moves;
  }

  void _collectSimple(
    Board board,
    Player player,
    PlacedPiece placed,
    List<Move> out,
  ) {
    final from = placed.position;
    if (placed.piece.isKing) {
      for (final d in _dirs) {
        var r = from.row + d[0];
        var c = from.col + d[1];
        while (board.inBounds(r, c) && board.atRC(r, c) == null) {
          out.add(Move(player: player, path: [from, Position(r, c)]));
          r += d[0];
          c += d[1];
        }
      }
    } else {
      final fwd = player.forward;
      for (final d in [
        [fwd, 0],
        [0, -1],
        [0, 1],
      ]) {
        final r = from.row + d[0];
        final c = from.col + d[1];
        if (board.inBounds(r, c) && board.atRC(r, c) == null) {
          out.add(Move(player: player, path: [from, Position(r, c)]));
        }
      }
    }
  }

  /// Toutes les prises d'un pas possibles depuis `from`.
  List<_Capture> _singleCaptures(
    Board board,
    Position from,
    Piece piece,
    List<Position> taken,
  ) {
    final result = <_Capture>[];
    final owner = piece.owner;

    if (piece.isKing) {
      for (final d in _dirs) {
        var r = from.row + d[0];
        var c = from.col + d[1];
        while (board.inBounds(r, c) && board.atRC(r, c) == null) {
          r += d[0];
          c += d[1];
        }
        if (!board.inBounds(r, c)) continue;
        final target = board.atRC(r, c)!;
        if (target.owner == owner) continue;
        final captured = Position(r, c);
        // Pièce déjà prise dans cette rafle : elle reste sur le plateau,
        // on ne peut ni la sauter une 2e fois ni passer au-delà.
        if (taken.contains(captured)) continue;
        var lr = r + d[0];
        var lc = c + d[1];
        while (board.inBounds(lr, lc) && board.atRC(lr, lc) == null) {
          result.add(_Capture(captured, Position(lr, lc)));
          lr += d[0];
          lc += d[1];
        }
      }
    } else {
      final fwd = owner.forward;
      for (final d in [
        [fwd, 0],
        [0, -1],
        [0, 1],
      ]) {
        final mr = from.row + d[0];
        final mc = from.col + d[1];
        final lr = from.row + 2 * d[0];
        final lc = from.col + 2 * d[1];
        if (!board.inBounds(lr, lc)) continue;
        final middle = board.atRC(mr, mc);
        final middlePos = Position(mr, mc);
        if (middle != null &&
            middle.owner != owner &&
            !taken.contains(middlePos) &&
            board.atRC(lr, lc) == null) {
          result.add(_Capture(middlePos, Position(lr, lc)));
        }
      }
    }
    return result;
  }

  /// Explore toutes les rafles complètes (jusqu'à ce qu'aucune prise ne soit
  /// possible avec la pièce qui joue).
  void _collectChains({
    required Board board,
    required Player player,
    required Position current,
    required Piece piece,
    required List<Position> path,
    required List<Position> taken,
    required List<Move> out,
  }) {
    final steps = _singleCaptures(board, current, piece, taken);
    if (steps.isEmpty) {
      if (taken.isNotEmpty) {
        out.add(Move(
          player: player,
          path: List<Position>.of(path),
          captured: List<Position>.of(taken),
        ));
      }
      return;
    }

    for (final step in steps) {
      // Un pion qui atteint la dernière rangée devient dame tout de suite et
      // poursuit la rafle comme dame (avec le choix de sa case d'arrivée).
      final becomesKing =
          !piece.isKing && step.landing.row == promotionRow(player);
      final nextPiece = becomesKing ? piece.promoted : piece;
      // La pièce prise reste sur le plateau jusqu'à la fin du coup (elle est
      // dans `taken`) : seule la pièce qui joue se déplace.
      final nextBoard = board.update((cells) {
        cells[board.indexOf(current)] = null;
        cells[board.indexOf(step.landing)] = nextPiece;
      });
      path.add(step.landing);
      taken.add(step.captured);
      _collectChains(
        board: nextBoard,
        player: player,
        current: step.landing,
        piece: nextPiece,
        path: path,
        taken: taken,
        out: out,
      );
      path.removeLast();
      taken.removeLast();
    }
  }

  // ---------------------------------------------------------------------------
  // Application d'un coup
  // ---------------------------------------------------------------------------

  @override
  GameState apply(GameState state, Move move) {
    final player = move.player;
    final source = state.board;
    final moving = source.at(move.from)!;

    // Promotion dès que le chemin touche la dernière rangée (même si la rafle
    // se poursuit ensuite et que la pièce termine ailleurs).
    final promotes = !moving.isKing &&
        move.path.skip(1).any((p) => p.row == promotionRow(player));
    final movedPiece = promotes ? moving.promoted : moving;

    var board = source.update((cells) {
      cells[source.indexOf(move.from)] = null;
      for (final c in move.captured) {
        cells[source.indexOf(c)] = null;
      }
      cells[source.indexOf(move.to)] = movedPiece;
    });
    board = _promoteLonePieces(board);

    final next = player.opponent;
    final ply = state.ply + 1;
    final quiet = (move.isCapture || !moving.isKing) ? 0 : state.quietPlies + 1;

    GameState finished(GameResult result) => GameState(
          board: board,
          turn: next,
          legalMoves: const [],
          result: result,
          quietPlies: quiet,
          ply: ply,
        );

    if (board.count(next) == 0) {
      return finished(GameResult(winner: player, reason: EndReason.noPieces));
    }

    final legal = _generate(board, next);
    if (legal.isEmpty) {
      return finished(GameResult(winner: player, reason: EndReason.blocked));
    }

    if (board.count(Player.white) == 1 &&
        board.count(Player.black) == 1 &&
        !legal.first.isCapture) {
      return finished(const GameResult.draw(EndReason.lastPieces));
    }

    if (quiet >= quietLimit) {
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

  /// Règle maison : un joueur qui n'a plus qu'un pion le voit promu en dame.
  Board _promoteLonePieces(Board board) {
    var result = board;
    for (final player in Player.values) {
      if (board.count(player) != 1) continue;
      final only = board.piecesOf(player).first;
      if (only.piece.isKing) continue;
      final index = board.indexOf(only.position);
      final promoted = only.piece.promoted;
      result = result.update((cells) {
        cells[index] = promoted;
      });
    }
    return result;
  }
}
