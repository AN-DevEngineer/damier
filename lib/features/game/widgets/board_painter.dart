import 'package:damier/app/theme/board_themes.dart';
import 'package:flutter/material.dart';

enum BoardStyle {
  /// Cases alternées (damier 5x5).
  squares,

  /// Lignes et nœuds (damier 3x3 : les diagonales n'existent qu'au centre).
  nodes,
}

class BoardPainter extends CustomPainter {
  const BoardPainter({
    required this.theme,
    required this.size,
    required this.style,
  });

  final BoardTheme theme;
  final int size;
  final BoardStyle style;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final side = canvasSize.width;
    final cell = side / size;

    if (style == BoardStyle.squares) {
      _paintSquares(canvas, side, cell);
    } else {
      _paintNodes(canvas, side, cell);
    }

    // Relief léger : lumière en haut à gauche, ombre en bas à droite.
    final sheen = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withAlpha(26),
          Colors.transparent,
          Colors.black.withAlpha(36),
        ],
      ).createShader(Rect.fromLTWH(0, 0, side, side));
    canvas.drawRect(Rect.fromLTWH(0, 0, side, side), sheen);
  }

  void _paintSquares(Canvas canvas, double side, double cell) {
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final paint = Paint()
          ..color = (r + c).isEven ? theme.light : theme.dark;
        canvas.drawRect(Rect.fromLTWH(c * cell, r * cell, cell, cell), paint);
      }
    }
    final grid = Paint()
      ..color = theme.line.withAlpha(70)
      ..strokeWidth = 1;
    for (var i = 1; i < size; i++) {
      canvas.drawLine(Offset(i * cell, 0), Offset(i * cell, side), grid);
      canvas.drawLine(Offset(0, i * cell), Offset(side, i * cell), grid);
    }
  }

  void _paintNodes(Canvas canvas, double side, double cell) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, side, side),
      Paint()
        ..shader = RadialGradient(
          colors: [theme.light, Color.lerp(theme.light, theme.dark, 0.55)!],
        ).createShader(Rect.fromLTWH(0, 0, side, side)),
    );

    Offset p(int r, int c) => Offset(c * cell + cell / 2, r * cell + cell / 2);
    final stroke = Paint()
      ..color = theme.line
      ..strokeWidth = cell * 0.05
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < size; i++) {
      canvas.drawLine(p(i, 0), p(i, size - 1), stroke);
      canvas.drawLine(p(0, i), p(size - 1, i), stroke);
    }
    canvas.drawLine(p(0, 0), p(size - 1, size - 1), stroke);
    canvas.drawLine(p(0, size - 1), p(size - 1, 0), stroke);

    final node = Paint()..color = theme.line;
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final isCenter = r == 1 && c == 1;
        canvas.drawCircle(p(r, c), cell * (isCenter ? 0.13 : 0.09), node);
      }
    }
  }

  @override
  bool shouldRepaint(BoardPainter old) =>
      old.theme != theme || old.size != size || old.style != style;
}
