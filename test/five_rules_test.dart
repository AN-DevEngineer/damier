import 'package:damier/core/engine/board.dart';
import 'package:damier/core/engine/game_result.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/engine/position.dart';
import 'package:damier/core/variants/five_rules.dart';
import 'package:flutter_test/flutter_test.dart';

const rules = FiveRules();

Board board(List<String> rows) => Board.decode(5, rows.join());

void main() {
  test('position initiale : 2 coups pour les blancs, aucune prise', () {
    final s = rules.initialState();
    expect(s.legalMoves.length, 2);
    expect(s.legalMoves.any((m) => m.isCapture), isFalse);
  });

  test('prise obligatoire : seule la prise est proposée', () {
    final s = rules.stateFor(
      board(['w....', '.w...', '.b...', '.....', '....b']),
      Player.white,
    );
    expect(s.legalMoves.length, 1);
    expect(s.legalMoves.single.captured, [const Position(2, 1)]);
    expect(s.legalMoves.single.to, const Position(3, 1));
  });

  test('prise libre : prise simple ET rafle sont toutes deux proposées', () {
    final s = rules.stateFor(
      board(['wb...', 'b....', '.b...', '.....', '.....']),
      Player.white,
    );
    final sizes = s.legalMoves.map((m) => m.captured.length).toList()..sort();
    expect(sizes, [1, 2]);
  });

  test('promotion : un pion arrivé sur la dernière rangée devient dame', () {
    final s = rules.stateFor(
      board(['w..bb', '.....', '.....', 'w....', '.....']),
      Player.white,
    );
    final move = s.legalMoves.firstWhere(
      (m) => m.from == const Position(3, 0) && m.to == const Position(4, 0),
    );
    final next = rules.apply(s, move);
    expect(next.board.at(const Position(4, 0))!.isKing, isTrue);
    expect(next.result, isNull);
  });

  test('dame volante : peut se poser sur toutes les cases libres après la prise', () {
    final s = rules.stateFor(
      board(['W.b..', '.....', '.....', '.....', '....b']),
      Player.white,
    );
    expect(s.legalMoves.length, 2);
    for (final m in s.legalMoves) {
      expect(m.captured, [const Position(0, 2)]);
    }
  });

  test('prendre la dernière pièce adverse gagne la partie', () {
    final s = rules.stateFor(
      board(['w....', '.w...', '.b...', '.....', '.....']),
      Player.white,
    );
    final next = rules.apply(s, s.legalMoves.single);
    expect(next.result?.winner, Player.white);
    expect(next.result?.reason, EndReason.noPieces);
    expect(next.legalMoves, isEmpty);
  });

  test('un pion contre un pion sans prise : nulle', () {
    final s = rules.stateFor(
      board(['w....', '.....', '.....', '.....', '....b']),
      Player.white,
    );
    final next = rules.apply(s, s.legalMoves.first);
    expect(next.result?.isDraw, isTrue);
    expect(next.result?.reason, EndReason.lastPieces);
  });

  test('pas de promotion en cours de rafle : pas de saut arrière après la dernière rangée', () {
    // Scénario de la capture d'écran. Le pion blanc (2,0) saute (2,1), puis
    // (3,2) et s'arrête sur la dernière rangée (4,2). Il ne doit PAS reprendre
    // comme dame le pion noir (1,2) en remontant.
    final s = rules.stateFor(
      board(['....b', '..b..', 'wb...', '..b..', '.....']),
      Player.white,
    );
    expect(s.legalMoves.length, 1);
    final move = s.legalMoves.single;
    expect(move.captured, [const Position(2, 1), const Position(3, 2)]);
    expect(move.to, const Position(4, 2));

    // Promotion à la fin du coup.
    final next = rules.apply(s, move);
    expect(next.board.at(const Position(4, 2))!.isKing, isTrue);
    expect(next.board.at(const Position(1, 2)), isNotNull);
  });

  test('une dame ne passe pas sur une pièce déjà prise dans la même rafle', () {
    // Dame blanche seule (0,2) ; noirs (1,2), (2,1), (2,3).
    // Prendre les trois obligerait à repasser sur (2,1) déjà pris : impossible.
    final s = rules.stateFor(
      board(['..W..', '..b..', '.b.b.', '.....', '.....']),
      Player.white,
    );
    expect(s.legalMoves.every((m) => m.captured.length <= 2), isTrue);
    final doubles = s.legalMoves.where((m) => m.captured.length == 2).toList();
    expect(doubles, isNotEmpty);
    for (final m in doubles) {
      expect(rules.apply(s, m).result?.isDraw, isTrue);
    }
  });

  test('dame : pas de 3e prise en repassant sur sa propre rafle (capture d\'écran)', () {
    final s = rules.stateFor(
      board(['....b', '..b..', 'Wb...', '..b..', '.....']),
      Player.white,
    );
    expect(s.legalMoves.every((m) => m.captured.length <= 2), isTrue);
  });
}