import 'package:damier/core/ai/ai_factory.dart';
import 'package:damier/core/ai/ai_level.dart';
import 'package:damier/core/engine/position.dart';
import 'package:damier/core/variants/variant.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('l\'IA joue toujours un coup légal (5x5)', () {
    final state = GameVariant.five.rules.initialState();
    for (final level in AiLevel.values) {
      final move = AiFactory.create(GameVariant.five, level).pick(state);
      expect(state.legalMoves.contains(move), isTrue);
    }
  });

  test('l\'IA difficile trouve l\'alignement gagnant (3x3)', () {
    final rules = GameVariant.three.rules;
    var s = rules.initialState();
    for (final i in [0, 1, 4, 2]) {
      final target = Position(i ~/ 3, i % 3);
      s = rules.apply(s, s.legalMoves.firstWhere((m) => m.to == target));
    }
    final move = AiFactory.create(GameVariant.three, AiLevel.hard).pick(s);
    expect(move.to, const Position(2, 2));
  });
}
