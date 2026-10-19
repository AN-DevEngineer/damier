import 'package:damier/app/theme/board_themes.dart';
import 'package:flutter/material.dart';

/// Cadre en bois autour du plateau. `builder` reçoit le côté intérieur.
class BoardFrame extends StatelessWidget {
  const BoardFrame({
    super.key,
    required this.side,
    required this.theme,
    required this.builder,
  });

  final double side;
  final BoardTheme theme;
  final Widget Function(double inner) builder;

  @override
  Widget build(BuildContext context) {
    final pad = side * 0.04;
    final inner = side - pad * 2;
    return Container(
      width: side,
      height: side,
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [theme.frameTop, theme.frameBottom],
        ),
        borderRadius: BorderRadius.circular(side * 0.05),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(120),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(side * 0.02),
        child: SizedBox(width: inner, height: inner, child: builder(inner)),
      ),
    );
  }
}
