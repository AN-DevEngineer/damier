import 'dart:ui';

import 'package:damier/core/engine/position.dart';

/// Conversion entre cases du plateau et pixels.
/// `rotate` tourne le plateau de 180° pour que le camp du joueur soit en bas.
class BoardGeometry {
  const BoardGeometry({
    required this.size,
    required this.inner,
    required this.rotate,
  });

  final int size;
  final double inner;
  final bool rotate;

  double get cell => inner / size;

  Offset topLeft(Position p) {
    final r = rotate ? size - 1 - p.row : p.row;
    final c = rotate ? size - 1 - p.col : p.col;
    return Offset(c * cell, r * cell);
  }

  Offset center(Position p) => topLeft(p) + Offset(cell / 2, cell / 2);

  Position? cellAt(Offset local) {
    if (local.dx < 0 || local.dy < 0 || local.dx >= inner || local.dy >= inner) {
      return null;
    }
    final c = (local.dx / cell).floor().clamp(0, size - 1).toInt();
    final r = (local.dy / cell).floor().clamp(0, size - 1).toInt();
    return Position(rotate ? size - 1 - r : r, rotate ? size - 1 - c : c);
  }
}
