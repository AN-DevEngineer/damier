import 'package:damier/core/engine/player.dart';
import 'package:damier/core/puzzles/notation.dart';
import 'package:damier/core/puzzles/puzzle.dart';
import 'package:damier/core/puzzles/puzzle_catalog.dart';
import 'package:damier/core/puzzles/puzzle_goal.dart';
import 'package:damier/core/puzzles/puzzle_runner.dart';
import 'package:damier/core/puzzles/puzzle_verifier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final verifier = PuzzleVerifier();

  group('catalogue', () {
    test('identifiants uniques', () {
      final ids = PuzzleCatalog.all.map((p) => p.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('chaque puzzle a un titre, une idée et au moins un thème', () {
      for (final puzzle in PuzzleCatalog.all) {
        expect(puzzle.title, isNotEmpty, reason: puzzle.id);
        expect(puzzle.idea, isNotEmpty, reason: puzzle.id);
        expect(puzzle.themes, isNotEmpty, reason: puzzle.id);
      }
    });

    test('les identifiants se retrouvent', () {
      for (final puzzle in PuzzleCatalog.all) {
        expect(PuzzleCatalog.byId(puzzle.id), same(puzzle));
      }
      expect(PuzzleCatalog.byId('inconnu'), isNull);
    });

    for (final puzzle in PuzzleCatalog.all) {
      test('${puzzle.id} « ${puzzle.title} » est prouvé par le moteur', () {
        final report = verifier.verify(puzzle);
        expect(report.errors, isEmpty, reason: report.errors.join('\n'));
      });
    }
  });

  group('faits précis', () {
    test('A : la clé c4-b4 laisse un seul coup légal aux blancs, une prise', () {
      final start = PuzzleRunner.initialState(PuzzleCatalog.silentFault);
      expect(start.turn, Player.black);
      final after = PuzzleRunner.play(start, 'c4-b4');
      expect(after.legalMoves.length, 1);
      expect(Notation.moveName(after.legalMoves.single), 'a2xa4xc4');
    });

    test('A : la rafle finale fait quatre prises et couronne le pion', () {
      var state = PuzzleRunner.initialState(PuzzleCatalog.silentFault);
      state = PuzzleRunner.play(state, 'c4-b4');
      state = PuzzleRunner.play(state, 'a2xa4xc4');
      state = PuzzleRunner.play(state, 'c5xc3xc1xe1xe4');
      expect(state.board.count(Player.black), 4);
      expect(state.board.count(Player.white), 2);
      expect(state.board.countKings(Player.black), 1);
    });

    test('B : c5-b5 est un leurre, pas une réponse forcée', () {
      final report = verifier.verify(PuzzleCatalog.provocation);
      expect(report.errors, isEmpty);
      expect(report.notes.any((n) => n.contains('Leurre : c5-b5')), isTrue);
    });

    test('B : la rafle finale fait quatre prises et laisse 5 contre 2', () {
      var state = PuzzleRunner.initialState(PuzzleCatalog.provocation);
      for (final move in ['b1-b2', 'c5-b5', 'd3-d4', 'd5xd3', 'e3xc3xc5xa5xa2']) {
        state = PuzzleRunner.play(state, move);
      }
      expect(state.board.count(Player.white), 5);
      expect(state.board.count(Player.black), 2);
    });

    test('C : deux ordres possibles pour les deux premiers sacrifices', () {
      final solution = PuzzleCatalog.lastPawn.solution as PlayerTurn;
      expect(solution.options.keys.toSet(), {'e3-d3', 'b2-b3'});
    });

    test('C : après les trois sacrifices, le dernier pion devient dame', () {
      var state = PuzzleRunner.initialState(PuzzleCatalog.lastPawn);
      for (final move in ['e3-d3', 'e5xe3', 'b2-b3', 'b4xb2', 'c3-c4', 'e3xc3']) {
        state = PuzzleRunner.play(state, move);
      }
      expect(state.board.count(Player.white), 1);
      final piece = state.board.at(Notation.square('c4'));
      expect(piece, isNotNull);
      expect(piece!.isKing, isTrue);
    });

    test('C : la rafle de la dame gagne la partie', () {
      var state = PuzzleRunner.initialState(PuzzleCatalog.lastPawn);
      for (final move in [
        'e3-d3', 'e5xe3', 'b2-b3', 'b4xb2', 'c3-c4', 'e3xc3',
        'c4xc2xa2xa4',
      ]) {
        state = PuzzleRunner.play(state, move);
      }
      expect(state.result?.winner, Player.white);
    });
  });

  group('le vérificateur détecte les puzzles faux', () {
    test('une solution oubliée (b2-b3 retiré de C)', () {
      const finish = PlayerTurn({
        'c4xc2xa2xa4': PuzzleEnd(),
        'c4xc2xa2xa5': PuzzleEnd(),
      });
      const third = PlayerTurn({
        'c3-c4': OpponentReply('e3xc3', finish),
      });
      const incomplete = PlayerTurn({
        'e3-d3': OpponentReply(
          'e5xe3',
          PlayerTurn({'b2-b3': OpponentReply('b4xb2', third)}),
        ),
      });
      final broken = PuzzleCatalog.lastPawn.copyWith(solution: incomplete);
      final report = verifier.verify(broken);
      expect(report.isValid, isFalse);
      expect(report.errors.any((e) => e.contains('b2-b3')), isTrue);
    });

    test('un objectif trop ambitieux (avantage de 3 pour A)', () {
      final broken = PuzzleCatalog.silentFault.copyWith(
        goal: const AdvantageGoal(3),
      );
      expect(verifier.verify(broken).isValid, isFalse);
    });

    test('un coup illégal dans l’arbre', () {
      // c4-e2 n'est pas un coup : aucune pièce ne peut aller de c4 à e2.
      final broken = PuzzleCatalog.silentFault.copyWith(
        solution: const PlayerTurn({'c4-e2': PuzzleEnd()}),
      );
      final report = verifier.verify(broken);
      expect(report.isValid, isFalse);
      expect(report.errors.any((e) => e.contains('Coup illégal (c4-e2)')), isTrue);
    });

    test('un coup légal mais qui n’atteint pas l’objectif', () {
      // c4-c3 est légal (le pion noir avance), mais il ne mène à aucun avantage.
      final broken = PuzzleCatalog.silentFault.copyWith(
        solution: const PlayerTurn({'c4-c3': PuzzleEnd()}),
      );
      final report = verifier.verify(broken);
      expect(report.isValid, isFalse);
      expect(report.errors.any((e) => e.contains('Objectif non atteint')), isTrue);
    });
  });
}
