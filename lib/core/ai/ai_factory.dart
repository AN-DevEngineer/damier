import 'package:damier/core/ai/ai_level.dart';
import 'package:damier/core/ai/ai_player.dart';
import 'package:damier/core/ai/evaluators/five_evaluator.dart';
import 'package:damier/core/ai/evaluators/three_evaluator.dart';
import 'package:damier/core/ai/negamax_ai.dart';
import 'package:damier/core/variants/variant.dart';

class AiFactory {
  const AiFactory._();

  static AiPlayer create(GameVariant variant, AiLevel level) {
    final isFive = variant == GameVariant.five;
    final Evaluator evaluator =
        isFive ? const FiveEvaluator() : const ThreeEvaluator();

    switch (level) {
      case AiLevel.easy:
        return NegamaxAi(
          rules: variant.rules,
          evaluator: evaluator,
          maxDepth: 1,
          timeLimit: const Duration(milliseconds: 300),
          blunderChance: 0.35,
        );
      case AiLevel.medium:
        return NegamaxAi(
          rules: variant.rules,
          evaluator: evaluator,
          maxDepth: isFive ? 3 : 4,
          timeLimit: const Duration(milliseconds: 900),
          blunderChance: 0.08,
        );
      case AiLevel.hard:
        return NegamaxAi(
          rules: variant.rules,
          evaluator: evaluator,
          maxDepth: isFive ? 8 : 9,
          timeLimit: const Duration(milliseconds: 1800),
        );
    }
  }
}
