import 'package:damier/core/engine/board.dart';
import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/engine/position.dart';
import 'package:damier/core/puzzles/notation.dart';
import 'package:damier/core/puzzles/puzzle_catalog.dart';
import 'package:damier/core/puzzles/puzzle_runner.dart';
import 'package:damier/core/variants/five_rules.dart';
import 'package:damier/core/variants/three_rules.dart';
import 'package:damier/features/game/move_selection.dart';
import 'package:flutter_test/flutter_test.dart';

const five = FiveRules();
const three = ThreeRules();

Position sq(String name) => Notation.square(name);

void main() {
  group('5×5 : déplacement simple', () {
    late GameState state;
    late MoveSelection selection;

    setUp(() {
      state = five.initialState();
      selection = MoveSelection();
    });

    test('toucher un pion qui peut bouger le sélectionne et propose sa case', () {
      final result = selection.tap(const Position(1, 2), state);
      expect(result.outcome, SelectionOutcome.changed);
      expect(selection.origin, const Position(1, 2));

      final targets = selection.targets(state);
      expect(targets.map((t) => t.position), [const Position(2, 2)]);
      expect(targets.single.isCapture, isFalse);
    });

    test('toucher la case d’arrivée termine le coup', () {
      selection.tap(const Position(1, 2), state);
      final result = selection.tap(const Position(2, 2), state);
      expect(result.outcome, SelectionOutcome.completed);
      expect(result.move!.path, [const Position(1, 2), const Position(2, 2)]);
      expect(selection.origin, isNull);
      expect(selection.targets(state), isEmpty);
    });

    test('un pion bloqué est refusé avec un message', () {
      final result = selection.tap(const Position(0, 0), state);
      expect(result.outcome, SelectionOutcome.rejected);
      expect(result.message, MoveSelection.blockedMessage);
      expect(selection.origin, isNull);
    });

    test('toucher une case vide sans sélection ne fait rien', () {
      final result = selection.tap(const Position(2, 2), state);
      expect(result.outcome, SelectionOutcome.ignored);
    });

    test('toucher une pièce adverse sans sélection ne fait rien', () {
      final result = selection.tap(const Position(3, 3), state);
      expect(result.outcome, SelectionOutcome.ignored);
    });

    test('retoucher le pion sélectionné le désélectionne', () {
      selection.tap(const Position(1, 2), state);
      final result = selection.tap(const Position(1, 2), state);
      expect(result.outcome, SelectionOutcome.cleared);
      expect(selection.origin, isNull);
    });

    test('toucher un autre pion change la sélection', () {
      selection.tap(const Position(1, 2), state);
      final result = selection.tap(const Position(2, 1), state);
      expect(result.outcome, SelectionOutcome.changed);
      expect(selection.origin, const Position(2, 1));
    });

    test('toucher ailleurs désélectionne', () {
      selection.tap(const Position(1, 2), state);
      final result = selection.tap(const Position(4, 4), state);
      expect(result.outcome, SelectionOutcome.cleared);
      expect(selection.origin, isNull);
    });
  });

  group('5×5 : rafle case par case (puzzle « La faute silencieuse »)', () {
    late GameState state;
    late MoveSelection selection;

    setUp(() {
      // Noirs au trait, une seule rafle légale : c5xc3xc1xe1xe4.
      state = PuzzleRunner.initialState(PuzzleCatalog.silentFault);
      state = PuzzleRunner.play(state, 'c4-b4');
      state = PuzzleRunner.play(state, 'a2xa4xc4');
      selection = MoveSelection();
    });

    test('la prise est obligatoire et un seul pion peut jouer', () {
      expect(MoveSelection.mustCapture(state), isTrue);
      expect(MoveSelection.movableOrigins(state), {sq('c5')});
    });

    test('un pion qui ne peut pas prendre est refusé : prise obligatoire', () {
      final result = selection.tap(sq('b5'), state);
      expect(result.outcome, SelectionOutcome.rejected);
      expect(result.message, MoveSelection.mustCaptureMessage);
    });

    test('la rafle se joue case par case', () {
      expect(selection.tap(sq('c5'), state).outcome, SelectionOutcome.changed);
      expect(selection.isMidChain, isFalse);
      expect(selection.targets(state).map((t) => t.position), [sq('c3')]);
      expect(selection.targets(state).single.isCapture, isTrue);

      expect(selection.tap(sq('c3'), state).outcome, SelectionOutcome.changed);
      expect(selection.isMidChain, isTrue);
      expect(selection.trail, [sq('c3')]);
      expect(selection.targets(state).map((t) => t.position), [sq('c1')]);

      expect(selection.tap(sq('c1'), state).outcome, SelectionOutcome.changed);
      expect(selection.trail, [sq('c3'), sq('c1')]);

      expect(selection.tap(sq('e1'), state).outcome, SelectionOutcome.changed);

      final last = selection.tap(sq('e4'), state);
      expect(last.outcome, SelectionOutcome.completed);
      expect(Notation.moveName(last.move!), 'c5xc3xc1xe1xe4');
      expect(selection.origin, isNull);
      expect(selection.isMidChain, isFalse);
      expect(selection.trail, isEmpty);
    });

    test('en pleine rafle, toucher une autre case est refusé', () {
      selection.tap(sq('c5'), state);
      selection.tap(sq('c3'), state);

      final wrong = selection.tap(sq('a1'), state);
      expect(wrong.outcome, SelectionOutcome.rejected);
      expect(wrong.message, MoveSelection.finishChainMessage);
      expect(selection.isMidChain, isTrue);

      // Même un autre pion à soi ne peut pas être choisi.
      final other = selection.tap(sq('b5'), state);
      expect(other.message, MoveSelection.finishChainMessage);
      expect(selection.origin, sq('c5'));
    });
  });

  group('5×5 : prise libre', () {
    test('deux chemins possibles depuis le même pion : prise simple ou rafle', () {
      final board = Board.decode(
        5,
        ['wb...', 'b....', '.b...', '.....', '.....'].join(),
      );
      final state = five.stateFor(board, Player.white);
      final selection = MoveSelection();

      selection.tap(const Position(0, 0), state);
      final targets = selection.targets(state);
      expect(
        targets.map((t) => t.position).toSet(),
        {const Position(0, 2), const Position(2, 0)},
      );
      expect(targets.every((t) => t.isCapture), isTrue);

      // Chemin court : une seule prise.
      final simple = selection.tap(const Position(0, 2), state);
      expect(simple.outcome, SelectionOutcome.completed);
      expect(simple.move!.captured.length, 1);

      // Chemin long : une rafle en deux étapes.
      selection.tap(const Position(0, 0), state);
      expect(
        selection.tap(const Position(2, 0), state).outcome,
        SelectionOutcome.changed,
      );
      expect(
        selection.targets(state).map((t) => t.position),
        [const Position(2, 2)],
      );
      final done = selection.tap(const Position(2, 2), state);
      expect(done.outcome, SelectionOutcome.completed);
      expect(done.move!.captured.length, 2);
    });
  });

  group('3×3 : phase de pose', () {
    test('toutes les cases libres sont proposées, aucun pion ne « bouge »', () {
      final state = three.initialState();
      expect(MoveSelection.isPlacementPhase(state), isTrue);
      expect(MoveSelection.movableOrigins(state), isEmpty);

      final targets = MoveSelection().targets(state);
      expect(targets.length, 9);
      expect(targets.any((t) => t.isCapture), isFalse);
    });

    test('toucher une case libre pose le pion', () {
      final state = three.initialState();
      final result = MoveSelection().tap(const Position(1, 1), state);
      expect(result.outcome, SelectionOutcome.completed);
      expect(result.move!.isPlacement, isTrue);
      expect(result.move!.to, const Position(1, 1));
    });

    test('toucher une case occupée est refusé', () {
      var state = three.initialState();
      state = three.apply(
        state,
        state.legalMoves.firstWhere((m) => m.to == const Position(1, 1)),
      );
      final result = MoveSelection().tap(const Position(1, 1), state);
      expect(result.outcome, SelectionOutcome.rejected);
      expect(result.message, MoveSelection.occupiedMessage);
      expect(MoveSelection().targets(state).length, 8);
    });
  });
}
