import 'player.dart';

enum EndReason {
  /// Alignement de 3 pions par le centre (3x3).
  line,

  /// L'adversaire n'a plus de pièce.
  noPieces,

  /// L'adversaire ne peut plus jouer.
  blocked,

  /// 1 pièce contre 1 pièce sans prise possible.
  lastPieces,

  /// Trop de coups sans progression.
  moveLimit,
}

class GameResult {
  /// `null` = match nul.
  final Player? winner;
  final EndReason reason;

  const GameResult({this.winner, required this.reason});

  const GameResult.draw(EndReason reason) : this(reason: reason);

  bool get isDraw => winner == null;
}
