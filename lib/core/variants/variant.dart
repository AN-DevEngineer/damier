import 'package:damier/core/engine/board.dart';
import 'package:damier/core/engine/piece.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/engine/rules.dart';
import 'package:damier/core/variants/five_rules.dart';
import 'package:damier/core/variants/three_rules.dart';

/// Les deux jeux de l'application.
enum GameVariant {
  five,
  three;

  GameRules get rules =>
      this == GameVariant.five ? const FiveRules() : const ThreeRules();

  int get boardSize => rules.boardSize;

  String get title =>
      this == GameVariant.five ? 'Damier 5×5' : 'Trio 3×3';

  String get tagline => this == GameVariant.five
      ? '12 pions chacun, prise obligatoire, dames'
      : '3 pions chacun, alignez-les par le centre';

  String get duration =>
      this == GameVariant.five ? '5 à 15 min' : '1 à 3 min';

  /// Plateau d'illustration pour l'accueil.
  Board get previewBoard {
    if (this == GameVariant.five) return rules.initialState().board;
    const w = Piece(Player.white);
    const b = Piece(Player.black);
    return Board.empty(3).update((cells) {
      cells[0] = w;
      cells[4] = w;
      cells[5] = w;
      cells[2] = b;
      cells[6] = b;
      cells[7] = b;
    });
  }
}
