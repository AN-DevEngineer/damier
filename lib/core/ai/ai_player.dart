import 'dart:math';

import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/move.dart';

/// Un joueur artificiel : choisit un coup parmi `state.legalMoves`.
/// Doit être appelé sur un état non terminé.
abstract class AiPlayer {
  Move pick(GameState state);
}

class RandomAi implements AiPlayer {
  RandomAi([int? seed]) : _rng = Random(seed);

  final Random _rng;

  @override
  Move pick(GameState state) =>
      state.legalMoves[_rng.nextInt(state.legalMoves.length)];
}
