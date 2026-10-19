import 'dart:math' as math;

import 'package:damier/app/theme/board_themes.dart';
import 'package:damier/core/engine/piece.dart';
import 'package:damier/core/engine/player.dart';
import 'package:flutter/material.dart';

/// Un pion dessiné en code : disque tourné dans le bois, avec rainures.
/// Une dame porte une couronne dorée.
class PieceView extends StatelessWidget {
  const PieceView({
    super.key,
    required this.piece,
    required this.theme,
    required this.size,
    this.lifted = false,
  });

  final Piece piece;
  final BoardTheme theme;
  final double size;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _PiecePainter(piece: piece, theme: theme, lifted: lifted),
    );
  }
}

class _PiecePainter extends CustomPainter {
  const _PiecePainter({
    required this.piece,
    required this.theme,
    required this.lifted,
  });

  final Piece piece;
  final BoardTheme theme;
  final bool lifted;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    final isWhite = piece.owner == Player.white;

    final top = isWhite ? theme.whiteTop : theme.blackTop;
    final bottom = isWhite ? theme.whiteBottom : theme.blackBottom;
    final rim = isWhite ? theme.whiteRim : theme.blackRim;

    // Ombre portée (plus grande quand le pion est « soulevé »).
    canvas.drawCircle(
      c + Offset(0, r * (lifted ? 0.24 : 0.12)),
      r * 0.92,
      Paint()
        ..color = Colors.black.withAlpha(lifted ? 105 : 80)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          r * (lifted ? 0.24 : 0.13),
        ),
    );

    // Disque.
    final discRect = Rect.fromCircle(center: c, radius: r * 0.92);
    canvas.drawCircle(
      c,
      r * 0.92,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.5),
          radius: 1.1,
          colors: [top, bottom],
        ).createShader(discRect),
    );

    // Liseré extérieur.
    canvas.drawCircle(
      c,
      r * 0.92,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.07
        ..color = rim,
    );

    // Rainure intérieure.
    canvas.drawCircle(
      c,
      r * 0.66,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.05
        ..color = isWhite ? rim.withAlpha(120) : Colors.white.withAlpha(38),
    );

    // Reflet.
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.8),
      math.pi * 1.08,
      math.pi * 0.5,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.07
        ..color = Colors.white.withAlpha(isWhite ? 150 : 60),
    );

    if (piece.isKing) _paintCrown(canvas, c, r);
  }

  void _paintCrown(Canvas canvas, Offset c, double r) {
    final w = r * 0.78;
    final h = r * 0.52;
    final left = c.dx - w / 2;
    final topY = c.dy - h / 2;

    final path = Path()
      ..moveTo(left, topY + h)
      ..lineTo(left, topY + h * 0.22)
      ..lineTo(left + w * 0.25, topY + h * 0.6)
      ..lineTo(c.dx, topY)
      ..lineTo(left + w * 0.75, topY + h * 0.6)
      ..lineTo(left + w, topY + h * 0.22)
      ..lineTo(left + w, topY + h)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE08A), Color(0xFFE0A22A)],
        ).createShader(Rect.fromLTWH(left, topY, w, h)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = r * 0.05
        ..color = const Color(0xFF7A4E0C),
    );
  }

  @override
  bool shouldRepaint(_PiecePainter old) =>
      old.piece != piece || old.theme != theme || old.lifted != lifted;
}
