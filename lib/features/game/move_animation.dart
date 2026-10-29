import 'package:damier/core/engine/board.dart';
import 'package:damier/core/engine/move.dart';

/// Le dernier coup joué, pour que le plateau l'anime.
class MoveAnimation {
  const MoveAnimation({
    required this.id,
    required this.move,
    required this.before,
  });

  /// Numéro croissant : le plateau n'anime que les coups qu'il n'a pas vus.
  final int id;
  final Move move;

  /// Plateau AVANT le coup (pour dessiner les pièces prises qui disparaissent).
  final Board before;
}