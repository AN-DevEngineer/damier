import 'board.dart';
import 'game_state.dart';
import 'move.dart';
import 'player.dart';

/// Contrat commun aux deux damiers. L'interface, l'IA et les tests
/// ne parlent qu'à cette classe.
abstract class GameRules {
  const GameRules();

  int get boardSize;

  GameState initialState();

  /// Construit un état à partir d'un plateau (tests, problèmes, reprise).
  GameState stateFor(Board board, Player turn, {int quietPlies = 0});

  /// Applique un coup légal et renvoie le nouvel état
  /// (changement de tour, victoire, nulle, coups légaux suivants).
  GameState apply(GameState state, Move move);
}
