import 'package:damier/core/engine/game_result.dart';
import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/engine/position.dart';
import 'package:damier/core/variants/three_rules.dart';
import 'package:flutter_test/flutter_test.dart';

const rules = ThreeRules();

/// Joue une suite de poses (index 0 à 8, ligne par ligne).
GameState place(List<int> cells) {
  var s = rules.initialState();
  for (final i in cells) {
    final target = Position(i ~/ 3, i % 3);
    s = rules.apply(s, s.legalMoves.firstWhere((m) => m.to == target));
  }
  return s;
}

void main() {
  test('au départ : 9 poses possibles', () {
    final s = rules.initialState();
    expect(s.legalMoves.length, 9);
    expect(s.legalMoves.every((m) => m.isPlacement), isTrue);
  });

  test('la diagonale par le centre gagne', () {
    final s = place([0, 1, 4, 2, 8]);
    expect(s.result?.winner, Player.white);
    expect(s.result?.reason, EndReason.line);
  });

  test('trois pions sur un bord ne gagnent pas', () {
    final s = place([0, 3, 1, 5, 2]);
    expect(s.result, isNull);
  });

  test('après 6 poses on déplace : seuls des déplacements sont proposés', () {
    final s = place([0, 3, 1, 5, 2, 7]);
    expect(s.legalMoves.every((m) => !m.isPlacement), isTrue);
    // Seule case libre voisine : le centre.
    expect(s.legalMoves.length, 3);
    expect(s.legalMoves.every((m) => m.to == const Position(1, 1)), isTrue);
  });
}
