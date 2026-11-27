import 'dart:math' as math;

import 'package:damier/app/theme/app_theme.dart';
import 'package:damier/app/theme/board_themes.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/engine/position.dart';
import 'package:damier/features/game/board_driver.dart';
import 'package:damier/features/game/move_animation.dart';
import 'package:damier/features/game/widgets/board_frame.dart';
import 'package:damier/features/game/widgets/board_geometry.dart';
import 'package:damier/features/game/widgets/board_painter.dart';
import 'package:damier/features/game/widgets/piece_view.dart';
import 'package:flutter/material.dart';

/// Plateau interactif : dessine l'état du [BoardDriver] (partie ou puzzle), relaie les
/// touches et anime chaque coup (glissement, rafle, pièces prises qui s'effacent).
class BoardView extends StatefulWidget {
  const BoardView({
    super.key,
    required this.driver,
    required this.theme,
    required this.showHints,
  });

  final BoardDriver driver;
  final BoardTheme theme;
  final bool showHints;

  @override
  State<BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends State<BoardView>
    with SingleTickerProviderStateMixin {
  static const int _msPerStep = 240;

  late final AnimationController _anim;
  MoveAnimation? _playing;
  int _seenId = 0;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this);
    _seenId = widget.driver.animation?.id ?? 0;
    widget.driver.addListener(_onDriverChanged);
  }

  @override
  void didUpdateWidget(BoardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.driver != widget.driver) {
      oldWidget.driver.removeListener(_onDriverChanged);
      widget.driver.addListener(_onDriverChanged);
    }
  }

  @override
  void dispose() {
    widget.driver.removeListener(_onDriverChanged);
    _anim.dispose();
    super.dispose();
  }

  void _onDriverChanged() {
    final a = widget.driver.animation;
    if (a == null) {
      if (_playing != null && mounted) {
        _anim.stop();
        setState(() => _playing = null);
      }
      return;
    }
    if (a.id == _seenId) return;
    _seenId = a.id;

    final steps = math.max(a.move.path.length - 1, 1);
    _anim.duration = Duration(milliseconds: _msPerStep * steps);
    if (mounted) setState(() => _playing = a);
    _anim.forward(from: 0).whenComplete(() {
      if (mounted && identical(_playing, a)) setState(() => _playing = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.driver,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final side = math.min(constraints.maxWidth, constraints.maxHeight);
            return Center(
              child: BoardFrame(
                side: side,
                theme: widget.theme,
                builder: _buildInner,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInner(double inner) {
    final c = widget.driver;
    final board = c.board;
    final n = board.size;
    final theme = widget.theme;
    final geo = BoardGeometry(
      size: n,
      inner: inner,
      rotate: c.bottomSide == Player.white,
    );
    final cell = geo.cell;
    final pieceSize = cell * 0.8;
    final playing = _playing;
    final last = c.lastMove;

    Widget square(Position p, Widget child) {
      final o = geo.topLeft(p);
      return Positioned(
        left: o.dx,
        top: o.dy,
        width: cell,
        height: cell,
        child: IgnorePointer(child: child),
      );
    }

    final children = <Widget>[
      // Fond.
      Positioned.fill(
        child: CustomPaint(
          painter: BoardPainter(
            theme: theme,
            size: n,
            style: n == 3 ? BoardStyle.nodes : BoardStyle.squares,
          ),
        ),
      ),
    ];

    // Dernier coup.
    if (last != null && widget.showHints) {
      if (!last.isPlacement) {
        children.add(square(
          last.from,
          ColoredBox(color: theme.highlight.withAlpha(55)),
        ));
      }
      children.add(square(
        last.to,
        ColoredBox(color: theme.highlight.withAlpha(90)),
      ));
    }

    // Pion sélectionné.
    final origin = c.origin;
    if (origin != null) {
      children.add(square(
        origin,
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.highlight.withAlpha(70),
            border: Border.all(color: theme.highlight, width: 3),
          ),
        ),
      ));
    }

    // Pions qui doivent prendre (prise obligatoire).
    if (widget.showHints && c.mustCapture && origin == null) {
      for (final p in c.movableOrigins) {
        children.add(square(
          p,
          Center(
            child: Container(
              width: cell * 0.9,
              height: cell * 0.9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.ember.withAlpha(220),
                  width: 3,
                ),
              ),
            ),
          ),
        ));
      }
    }

    // Cases déjà atteintes pendant une rafle.
    for (final p in c.trail) {
      children.add(square(
        p,
        Center(
          child: Container(
            width: cell * 0.5,
            height: cell * 0.5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: theme.highlight, width: 3),
            ),
          ),
        ),
      ));
    }

    // Pièces posées sur le plateau.
    for (final placed in board.allPieces) {
      if (playing != null && placed.position == playing.move.to) continue;
      final selected = origin != null && placed.position == origin;
      children.add(square(
        placed.position,
        Center(
          child: PieceView(
            piece: placed.piece,
            theme: theme,
            size: pieceSize,
            lifted: selected,
          ),
        ),
      ));
    }

    // Destinations possibles.
    for (final hint in c.targets) {
      children.add(square(
        hint.position,
        Center(
          child: hint.isCapture
              ? Container(
                  width: cell * 0.38,
                  height: cell * 0.38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.ember.withAlpha(200),
                    border: Border.all(color: Colors.white70, width: 2),
                  ),
                )
              : Container(
                  width: cell * 0.26,
                  height: cell * 0.26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.highlight.withAlpha(230),
                    border: Border.all(color: Colors.black26, width: 1.5),
                  ),
                ),
        ),
      ));
    }

    // Case désignée par un indice (puzzles).
    for (final hint in c.targets) {
      if (!hint.isHint) continue;
      children.add(square(
        hint.position,
        Center(
          child: Container(
            width: cell * 0.66,
            height: cell * 0.66,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.amber, width: 4),
            ),
          ),
        ),
      ));
    }

    // Animation du coup qui vient d'être joué.
    if (playing != null) {
      children.add(
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _anim,
              builder: (context, _) =>
                  _buildAnimation(playing, geo, theme, pieceSize),
            ),
          ),
        ),
      );
    }

    // Zone tactile.
    children.add(
      Positioned.fill(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final p = geo.cellAt(details.localPosition);
            if (p != null) c.onCellTap(p);
          },
        ),
      ),
    );

    return Stack(children: children);
  }

  Widget _buildAnimation(
    MoveAnimation a,
    BoardGeometry geo,
    BoardTheme theme,
    double pieceSize,
  ) {
    final t = _anim.value;
    final move = a.move;
    final cell = geo.cell;
    final steps = math.max(move.path.length - 1, 1);
    final seg = (t * steps).clamp(0.0, steps.toDouble()).toDouble();
    final widgets = <Widget>[];

    // Pièces prises : elles s'effacent quand le pion passe par-dessus.
    for (var i = 0; i < move.captured.length; i++) {
      final ghost = a.before.at(move.captured[i]);
      if (ghost == null) continue;
      final fade = ((seg - (i + 0.5)) / 0.5).clamp(0.0, 1.0).toDouble();
      final o = geo.topLeft(move.captured[i]);
      widgets.add(Positioned(
        left: o.dx,
        top: o.dy,
        width: cell,
        height: cell,
        child: Center(
          child: Opacity(
            opacity: 1 - fade,
            child: Transform.scale(
              scale: 1 - 0.3 * fade,
              child: PieceView(piece: ghost, theme: theme, size: pieceSize),
            ),
          ),
        ),
      ));
    }

    // Pièce qui joue.
    final piece = widget.driver.board.at(move.to);
    if (piece != null) {
      Offset pos;
      double scale = 1.0;
      if (move.isPlacement || move.path.length < 2) {
        pos = geo.topLeft(move.to);
        scale = Curves.easeOutBack.transform(t.clamp(0.0, 1.0).toDouble());
      } else {
        final i = math.min(seg.floor(), steps - 1);
        final local = Curves.easeInOut.transform(seg - i);
        pos = Offset.lerp(
          geo.topLeft(move.path[i]),
          geo.topLeft(move.path[i + 1]),
          local,
        )!;
        scale = 1.0 + 0.08 * math.sin(math.pi * local);
      }
      widgets.add(Positioned(
        left: pos.dx,
        top: pos.dy,
        width: cell,
        height: cell,
        child: Center(
          child: Transform.scale(
            scale: scale,
            child: PieceView(
              piece: piece,
              theme: theme,
              size: pieceSize,
              lifted: true,
            ),
          ),
        ),
      ));
    }

    return Stack(children: widgets);
  }
}