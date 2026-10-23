import 'package:damier/core/ai/ai_player.dart';
import 'package:damier/core/ai/three_ai.dart';
import 'package:damier/core/engine/game_state.dart';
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

ThreeAi ai(ThreeProfile profile, int seed) =>
    ThreeAi(rules: rules, profile: profile, seed: seed);

/// Difficile « rapide » pour les tests : même logique, recherche courte,
/// et une erreur à CHAQUE coup (si une erreur plausible existe).
const fastHardAlwaysErring = ThreeProfile(
  placement: PhaseProfile(perfect: true, errorChance: 1.0),
  movement: PhaseProfile(perfect: true, errorChance: 1.0),
  perfectDepth: 5,
  timeLimit: Duration(milliseconds: 300),
);

void main() {
  // Blancs 0 et 4 : ils menacent de poser en 8 (diagonale). Aux noirs de jouer.
  final threatened = place([0, 1, 4]);
  // Noirs 2 et 4 alignés avec 6 libre : les noirs gagnent en posant en 6.
  final blackCanWin = place([0, 2, 1, 4, 3]);

  test('Facile : bloque toujours la menace à la pose', () {
    for (var seed = 0; seed < 50; seed++) {
      final move = ai(ThreeProfile.easy, seed).pick(threatened);
      expect(move.to, const Position(2, 2), reason: 'graine $seed');
    }
  });

  test('Moyen : prend toujours une victoire visible', () {
    for (var seed = 0; seed < 50; seed++) {
      final move = ai(ThreeProfile.medium, seed).pick(blackCanWin);
      expect(move.to, const Position(2, 0), reason: 'graine $seed');
    }
  });

  test('Moyen : bloque une menace seulement une fois sur deux environ', () {
    var blocks = 0;
    const games = 400;
    for (var seed = 0; seed < games; seed++) {
      final move = ai(ThreeProfile.medium, seed).pick(threatened);
      if (move.to == const Position(2, 2)) blocks++;
    }
    final rate = blocks / games;
    expect(rate, greaterThan(0.35));
    expect(rate, lessThan(0.75));
  });

  test('Difficile : même en erreur, ne laisse jamais gagner tout de suite', () {
    // Seul le blocage en (2,2) est sûr : l'erreur « plausible » n'existe donc pas.
    for (var seed = 0; seed < 20; seed++) {
      final move = ai(fastHardAlwaysErring, seed).pick(threatened);
      expect(move.to, const Position(2, 2), reason: 'graine $seed');
    }
  });

  test('Difficile : prend toujours une victoire visible', () {
    for (var seed = 0; seed < 20; seed++) {
      final move = ai(ThreeProfile.hard, seed).pick(blackCanWin);
      expect(move.to, const Position(2, 0), reason: 'graine $seed');
    }
  });

  test('tous les niveaux jouent des coups légaux sur des parties complètes', () {
    final profiles = <String, ThreeProfile>{
      'facile': ThreeProfile.easy,
      'moyen': ThreeProfile.medium,
      'difficile (rapide)': fastHardAlwaysErring,
    };
    profiles.forEach((name, profile) {
      for (var game = 0; game < 4; game++) {
        var s = rules.initialState();
        final player = ThreeAi(rules: rules, profile: profile, seed: game);
        final opponent = RandomAi(game);
        var plies = 0;
        while (!s.isOver && plies < 120) {
          final aiTurn = plies.isEven == game.isEven;
          final AiPlayer mover = aiTurn ? player : opponent;
          final move = mover.pick(s);
          expect(s.legalMoves.contains(move), isTrue, reason: name);
          s = rules.apply(s, move);
          plies++;
        }
      }
    });
  });
}
