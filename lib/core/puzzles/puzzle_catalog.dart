import 'package:damier/core/engine/player.dart';
import 'package:damier/core/puzzles/puzzle.dart';
import 'package:damier/core/puzzles/puzzle_goal.dart';

/// La liste des puzzles. Chaque puzzle est prouvé par `puzzle_catalog_test.dart`
/// avec les vraies règles : si une règle change, les tests nomment les puzzles
/// à corriger.
///
/// Les schémas se lisent comme à l'écran quand les blancs sont en bas
/// (rangée 5 en haut, colonne a à gauche).
class PuzzleCatalog {
  const PuzzleCatalog._();

  static const List<Puzzle> all = [silentFault, provocation, lastPawn];

  static Puzzle? byId(String id) {
    for (final puzzle in all) {
      if (puzzle.id == id) return puzzle;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // A — Punir une faute silencieuse
  // ---------------------------------------------------------------------------

  static const PuzzleNode _silentFaultFinish = PlayerTurn({
    'c5xc3xc1xe1xe4': PuzzleEnd(),
  });

  static const Puzzle silentFault = Puzzle(
    id: 'dominer-001',
    title: 'La faute silencieuse',
    category: PuzzleCategory.dominate,
    difficulty: PuzzleDifficulty.intermediate,
    themes: [PuzzleTheme.punish, PuzzleTheme.sacrifice],
    diagram: ['.NNNN', '..N..', 'N...B', '.BB..', 'BB.B.'],
    turn: Player.white,
    history: ['b2-a2'],
    playerSide: Player.black,
    goal: AdvantageGoal(2),
    solution: PlayerTurn({
      'c4-b4': OpponentReply('a2xa4xc4', _silentFaultFinish),
    }),
    idea: 'Les blancs viennent de jouer b2-a2, un coup qui paraît sans danger. '
        'Les noirs sacrifient c4-b4 : la prise est obligatoire, a2 prend a3 '
        'puis b4 et vient se poser en c4, juste devant c5. Les noirs '
        'enchaînent alors une rafle de quatre prises : c5 prend c4 et c2 et '
        'devient dame en c1, puis la dame prend d1 et e3. Bilan : quatre '
        'pions contre deux.',
  );

  // ---------------------------------------------------------------------------
  // B — Provoquer l'erreur
  // ---------------------------------------------------------------------------

  static const PuzzleNode _provocationFinish = PlayerTurn({
    'e3xc3xc5xa5xa2': PuzzleEnd(),
  });

  static const Puzzle provocation = Puzzle(
    id: 'dominer-002',
    title: 'Provoquer l’erreur',
    category: PuzzleCategory.dominate,
    difficulty: PuzzleDifficulty.intermediate,
    themes: [PuzzleTheme.provocation, PuzzleTheme.sacrifice],
    diagram: ['..NNN', '..N.N', 'N..BB', '....B', 'BB..B'],
    turn: Player.white,
    playerSide: Player.white,
    goal: AdvantageGoal(3),
    solution: PlayerTurn({
      'b1-b2': OpponentReply(
        'c5-b5',
        PlayerTurn({
          'd3-d4': OpponentReply('d5xd3', _provocationFinish),
        }),
      ),
    }),
    idea: 'b1-b2 prépare b2-a2, qui menace le pion a3 : la menace est réelle. '
        'En voulant protéger a3, les noirs jouent c5-b5 pour amener un '
        'défenseur en a5. Cette défense paraît naturelle, mais elle permet le '
        'sacrifice d3-d4 : d5 doit prendre d4, puis la rafle e3xc3xc5xa5xa2 '
        'prend quatre pions et couronne en c5. Attention : c4-b4 était une '
        'défense correcte, ce piège n’est donc pas forcé.',
  );

  // ---------------------------------------------------------------------------
  // C — L'avantage du dernier pion
  // ---------------------------------------------------------------------------

  static const PuzzleNode _lastPawnFinish = PlayerTurn({
    'c4xc2xa2xa4': PuzzleEnd(),
    'c4xc2xa2xa5': PuzzleEnd(),
  });

  static const PuzzleNode _lastPawnThird = PlayerTurn({
    'c3-c4': OpponentReply('e3xc3', _lastPawnFinish),
  });

  static const Puzzle lastPawn = Puzzle(
    id: 'gagner-001',
    title: 'L’avantage du dernier pion',
    category: PuzzleCategory.win,
    difficulty: PuzzleDifficulty.expert,
    themes: [PuzzleTheme.lastPawn, PuzzleTheme.sacrifice],
    diagram: ['....N', 'NN..B', '..B.B', '.B...', '.....'],
    turn: Player.black,
    history: ['a4-a3'],
    playerSide: Player.white,
    goal: WinGoal(),
    solution: PlayerTurn({
      // Les deux premiers sacrifices se jouent dans n'importe quel ordre.
      'e3-d3': OpponentReply(
        'e5xe3',
        PlayerTurn({
          'b2-b3': OpponentReply('b4xb2', _lastPawnThird),
        }),
      ),
      'b2-b3': OpponentReply(
        'b4xb2',
        PlayerTurn({
          'e3-d3': OpponentReply('e5xe3', _lastPawnThird),
        }),
      ),
    }),
    idea: 'Les blancs ont quatre pions contre trois. Trois sacrifices '
        'consécutifs, chacun obligeant les noirs à prendre : e3-d3 laisse e5 '
        'prendre e4, b2-b3 force b4xb2, puis c3-c4 force e3xc3. Il ne reste '
        'alors qu’un pion blanc, c4 : la règle maison du dernier pion le '
        'couronne aussitôt, et la dame prend c3, b2 et a3 en une seule rafle. '
        'Sans cette règle, le pion c4 ne pourrait pas reprendre en arrière.',
  );
}
