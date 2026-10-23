import 'package:damier/core/ai/ai_level.dart';
import 'package:damier/core/ai/ai_player.dart';
import 'package:damier/core/ai/evaluators/five_evaluator.dart';
import 'package:damier/core/ai/negamax_ai.dart';
import 'package:damier/core/ai/three_ai.dart';
import 'package:damier/core/variants/variant.dart';

class AiFactory {
  const AiFactory._();

  static AiPlayer create(GameVariant variant, AiLevel level) {
    switch (variant) {
      case GameVariant.three:
        return _createThree(variant, level);
      case GameVariant.five:
        return _createFive(variant, level);
    }
  }

  /// 3x3 : comportements décrits dans `three_ai.dart` (un profil par niveau).
  static AiPlayer _createThree(GameVariant variant, AiLevel level) {
    final profile = switch (level) {
      AiLevel.easy => ThreeProfile.easy,
      AiLevel.medium => ThreeProfile.medium,
      AiLevel.hard => ThreeProfile.hard,
    };
    return ThreeAi(rules: variant.rules, profile: profile);
  }

  /// 5x5 : recherche négamax ; le niveau règle la profondeur et les erreurs.
  static AiPlayer _createFive(GameVariant variant, AiLevel level) {
    const evaluator = FiveEvaluator();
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
          maxDepth: 3,
          timeLimit: const Duration(milliseconds: 900),
          blunderChance: 0.08,
        );
      case AiLevel.hard:
        return NegamaxAi(
          rules: variant.rules,
          evaluator: evaluator,
          maxDepth: 8,
          timeLimit: const Duration(milliseconds: 1800),
        );
    }
  }
}
