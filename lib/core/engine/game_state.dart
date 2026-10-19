import 'board.dart';
import 'game_result.dart';
import 'move.dart';
import 'player.dart';

/// Photographie complète d'une partie à un instant donné.
/// `legalMoves` est calculé par les règles : c'est la SEULE source de vérité
/// pour savoir ce qu'on a le droit de jouer.
class GameState {
  final Board board;
  final Player turn;
  final List<Move> legalMoves;
  final GameResult? result;

  /// Nombre de coups consécutifs sans progression (règle de nulle).
  final int quietPlies;

  /// Nombre de coups joués depuis le début.
  final int ply;

  const GameState({
    required this.board,
    required this.turn,
    required this.legalMoves,
    this.result,
    this.quietPlies = 0,
    this.ply = 0,
  });

  bool get isOver => result != null;
}
