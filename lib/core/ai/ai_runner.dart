import 'dart:isolate';

import 'package:damier/core/ai/ai_factory.dart';
import 'package:damier/core/ai/ai_level.dart';
import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/move.dart';
import 'package:damier/core/variants/variant.dart';

/// Lance la réflexion de l'IA dans un isolate pour ne jamais figer l'interface.
class AiRunner {
  const AiRunner._();

  static Future<Move> pick({
    required GameVariant variant,
    required GameState state,
    required AiLevel level,
  }) async {
    try {
      return await Isolate.run(() => _pick(variant, state, level));
    } on UnsupportedError {
      // Plateformes sans isolates (web) : calcul direct.
      return _pick(variant, state, level);
    }
  }

  static Move _pick(GameVariant variant, GameState state, AiLevel level) =>
      AiFactory.create(variant, level).pick(state);
}
