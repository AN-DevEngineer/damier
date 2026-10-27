import 'package:damier/core/engine/player.dart';
import 'package:damier/core/puzzles/puzzle_goal.dart';

enum PuzzleCategory {
  dominate,
  win;

  String get label => switch (this) {
        PuzzleCategory.dominate => 'Dominer le jeu',
        PuzzleCategory.win => 'Gagner la partie',
      };
}

enum PuzzleDifficulty {
  beginner,
  intermediate,
  expert;

  String get label => switch (this) {
        PuzzleDifficulty.beginner => 'Débutant',
        PuzzleDifficulty.intermediate => 'Intermédiaire',
        PuzzleDifficulty.expert => 'Expert',
      };
}

enum PuzzleTheme {
  lastPawn,
  sacrifice,
  punish,
  provocation;

  String get label => switch (this) {
        PuzzleTheme.lastPawn => 'Le dernier pion',
        PuzzleTheme.sacrifice => 'Sacrifice',
        PuzzleTheme.punish => 'Punir une faute',
        PuzzleTheme.provocation => 'Provocation',
      };
}

/// Arbre de solution d'un puzzle. Les coups s'écrivent avec [Notation].
sealed class PuzzleNode {
  const PuzzleNode();
}

/// Le joueur doit jouer l'un des coups de [options] ; chaque coup mène à sa suite.
/// Plusieurs options = plusieurs solutions acceptées.
final class PlayerTurn extends PuzzleNode {
  const PlayerTurn(this.options);

  final Map<String, PuzzleNode> options;
}

/// L'adversaire joue [move] automatiquement.
/// Soit une réponse forcée (un seul coup légal), soit un leurre (la défense
/// naturelle mais fautive, que le puzzle suppose jouée).
final class OpponentReply extends PuzzleNode {
  const OpponentReply(this.move, this.next);

  final String move;
  final PuzzleNode next;
}

/// Fin du puzzle : l'objectif doit être atteint.
final class PuzzleEnd extends PuzzleNode {
  const PuzzleEnd();
}

/// Un puzzle du damier 5×5.
///
/// Déroulement : on place le schéma [diagram] (trait à [turn]), on rejoue les
/// coups d'amorce [history], puis le joueur ([playerSide]) cherche, en suivant
/// l'arbre [solution], à atteindre [goal].
class Puzzle {
  const Puzzle({
    required this.id,
    required this.title,
    required this.category,
    required this.difficulty,
    required this.themes,
    required this.diagram,
    required this.turn,
    this.history = const [],
    required this.playerSide,
    required this.goal,
    required this.solution,
    required this.idea,
  });

  final String id;
  final String title;
  final PuzzleCategory category;
  final PuzzleDifficulty difficulty;
  final List<PuzzleTheme> themes;

  /// Schéma de départ, vue des blancs (voir `Notation`).
  final List<String> diagram;

  /// Camp qui a le trait dans le schéma de départ.
  final Player turn;

  /// Coups d'amorce rejoués automatiquement avant que le joueur cherche.
  final List<String> history;

  /// Camp du joueur : celui qui a le trait une fois l'amorce jouée.
  final Player playerSide;

  final PuzzleGoal goal;
  final PuzzleNode solution;

  /// Explication de l'expert, affichée après la réussite.
  final String idea;

  Puzzle copyWith({String? id, PuzzleGoal? goal, PuzzleNode? solution}) {
    return Puzzle(
      id: id ?? this.id,
      title: title,
      category: category,
      difficulty: difficulty,
      themes: themes,
      diagram: diagram,
      turn: turn,
      history: history,
      playerSide: playerSide,
      goal: goal ?? this.goal,
      solution: solution ?? this.solution,
      idea: idea,
    );
  }
}
