import 'package:damier/core/engine/position.dart';
import 'package:damier/core/puzzles/notation.dart';
import 'package:damier/core/puzzles/puzzle_catalog.dart';
import 'package:damier/core/puzzles/puzzle_runner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cases : a1, e5 et b2 (vue des blancs)', () {
    expect(Notation.square('a1'), const Position(0, 4));
    expect(Notation.square('e5'), const Position(4, 0));
    expect(Notation.square('b2'), const Position(1, 3));
  });

  test('aller-retour sur les 25 cases', () {
    for (final file in Notation.files.split('')) {
      for (var rank = 1; rank <= 5; rank++) {
        final name = '$file$rank';
        expect(Notation.squareName(Notation.square(name)), name);
      }
    }
  });

  test('cases invalides', () {
    for (final bad in ['', 'a', 'f1', 'a0', 'a6', 'aa', 'b22']) {
      expect(() => Notation.square(bad), throwsFormatException, reason: bad);
    }
  });

  test('chemins : déplacement et rafle', () {
    expect(Notation.path('b2-a2'), [Notation.square('b2'), Notation.square('a2')]);
    expect(Notation.path('c5xc3xc1xe1xe4').length, 5);
    expect(() => Notation.path('b2'), throwsFormatException);
  });

  test('la position de départ du 5x5 : blancs en bas, noirs en haut', () {
    final start = PuzzleRunner.rules.initialState();
    expect(Notation.diagramFromBoard(start.board), [
      'NNNNN',
      'NNNNN',
      'NN.BB',
      'BBBBB',
      'BBBBB',
    ]);
  });

  test('schémas des puzzles : aller-retour exact', () {
    for (final puzzle in PuzzleCatalog.all) {
      final board = Notation.boardFromDiagram(puzzle.diagram);
      expect(Notation.diagramFromBoard(board), puzzle.diagram, reason: puzzle.id);
    }
  });

  test('schémas invalides', () {
    expect(() => Notation.boardFromDiagram(['.....']), throwsFormatException);
    expect(
      () => Notation.boardFromDiagram(['.....', '.....', '.....', '.....', '....X']),
      throwsFormatException,
    );
  });

  test('les noms de coups se relisent : écrire puis retrouver chaque coup légal', () {
    final start = PuzzleRunner.rules.initialState();
    for (final move in start.legalMoves) {
      final found = Notation.findMove(start.legalMoves, Notation.moveName(move));
      expect(found, move);
    }
  });
}
