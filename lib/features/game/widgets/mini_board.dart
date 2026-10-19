import 'package:damier/app/theme/board_themes.dart';
import 'package:damier/core/engine/board.dart';
import 'package:damier/features/game/widgets/board_frame.dart';
import 'package:damier/features/game/widgets/board_geometry.dart';
import 'package:damier/features/game/widgets/board_painter.dart';
import 'package:damier/features/game/widgets/piece_view.dart';
import 'package:flutter/material.dart';

/// Plateau statique (accueil, choix du thème). Aucune interaction.
class MiniBoard extends StatelessWidget {
  const MiniBoard({
    super.key,
    required this.board,
    required this.theme,
    required this.side,
  });

  final Board board;
  final BoardTheme theme;
  final double side;

  @override
  Widget build(BuildContext context) {
    final style = board.size == 3 ? BoardStyle.nodes : BoardStyle.squares;
    return BoardFrame(
      side: side,
      theme: theme,
      builder: (inner) {
        final geo = BoardGeometry(size: board.size, inner: inner, rotate: false);
        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: BoardPainter(theme: theme, size: board.size, style: style),
              ),
            ),
            for (final placed in board.allPieces)
              Positioned(
                left: geo.topLeft(placed.position).dx,
                top: geo.topLeft(placed.position).dy,
                width: geo.cell,
                height: geo.cell,
                child: Center(
                  child: PieceView(
                    piece: placed.piece,
                    theme: theme,
                    size: geo.cell * 0.8,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
