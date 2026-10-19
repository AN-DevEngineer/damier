import 'package:damier/core/ai/ai_level.dart';
import 'package:damier/core/engine/move.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/variants/variant.dart';

enum OpponentMode { friend, computer }

/// Réglages d'une partie. `initialMoves` sert à reprendre une partie sauvegardée.
class GameConfig {
  final GameVariant variant;
  final OpponentMode mode;
  final Player humanSide;
  final AiLevel level;
  final List<Move> initialMoves;

  const GameConfig({
    required this.variant,
    required this.mode,
    this.humanSide = Player.white,
    this.level = AiLevel.medium,
    this.initialMoves = const [],
  });

  GameConfig copyWith({List<Move>? initialMoves}) => GameConfig(
        variant: variant,
        mode: mode,
        humanSide: humanSide,
        level: level,
        initialMoves: initialMoves ?? this.initialMoves,
      );

  /// Camp affiché en bas de l'écran.
  Player get bottomSide =>
      mode == OpponentMode.computer ? humanSide : Player.white;

  Map<String, dynamic> toJson() => {
        'variant': variant.name,
        'mode': mode.name,
        'human': humanSide.name,
        'level': level.name,
        'moves': initialMoves.map((m) => m.toJson()).toList(),
      };

  factory GameConfig.fromJson(Map<String, dynamic> json) => GameConfig(
        variant: GameVariant.values.byName(json['variant'] as String),
        mode: OpponentMode.values.byName(json['mode'] as String),
        humanSide: Player.values.byName(json['human'] as String),
        level: AiLevel.values.byName(json['level'] as String),
        initialMoves: (json['moves'] as List)
            .map((e) => Move.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}
