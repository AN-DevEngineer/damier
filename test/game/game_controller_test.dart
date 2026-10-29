import 'package:damier/core/engine/player.dart';
import 'package:damier/core/engine/position.dart';
import 'package:damier/core/variants/variant.dart';
import 'package:damier/features/game/board_driver.dart';
import 'package:damier/features/game/game_config.dart';
import 'package:damier/features/game/game_controller.dart';
import 'package:damier/features/game/move_selection.dart';
import 'package:damier/services/app_services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Contrôleur de partie « à deux » sur un stockage en mémoire.
/// Les vibrations sont coupées : aucun appel à la plateforme dans les tests.
Future<GameController> newController(
  GameVariant variant, {
  GameConfig? config,
}) async {
  SharedPreferences.setMockInitialValues({});
  final services = await AppServices.load();
  services.settings.setHaptics(false);
  final controller = GameController(
    config: config ?? GameConfig(variant: variant, mode: OpponentMode.friend),
    services: services,
  );
  addTearDown(controller.dispose);
  return controller;
}

void main() {
  test('5×5 : toucher un pion puis sa case joue un coup', () async {
    final controller = await newController(GameVariant.five);
    expect(controller.state.turn, Player.white);

    controller.onCellTap(const Position(1, 2));
    expect(controller.origin, const Position(1, 2));
    expect(controller.targets.map((t) => t.position), [const Position(2, 2)]);

    controller.onCellTap(const Position(2, 2));
    expect(controller.movesPlayed, 1);
    expect(controller.state.turn, Player.black);
    expect(controller.origin, isNull);
    expect(controller.lastMove!.to, const Position(2, 2));
    expect(controller.animation!.id, 1);
  });

  test('chaque changement de sélection prévient les écouteurs', () async {
    final controller = await newController(GameVariant.five);
    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.onCellTap(const Position(1, 2)); // sélection
    expect(notifications, 1);
    controller.onCellTap(const Position(1, 2)); // désélection
    expect(notifications, 2);
    controller.onCellTap(const Position(2, 2)); // case vide, rien sélectionné
    expect(notifications, 2);
  });

  test('un pion bloqué affiche un message', () async {
    final controller = await newController(GameVariant.five);
    controller.onCellTap(const Position(0, 0));
    expect(controller.notice, MoveSelection.blockedMessage);
    expect(controller.movesPlayed, 0);
  });

  test('annuler et recommencer', () async {
    final controller = await newController(GameVariant.five);
    controller.onCellTap(const Position(1, 2));
    controller.onCellTap(const Position(2, 2));
    expect(controller.canUndo, isTrue);

    controller.undo();
    expect(controller.movesPlayed, 0);
    expect(controller.state.turn, Player.white);
    expect(controller.animation, isNull);

    controller.onCellTap(const Position(1, 2));
    controller.onCellTap(const Position(2, 2));
    controller.restart();
    expect(controller.movesPlayed, 0);
    expect(controller.origin, isNull);
  });

  test('3×3 : toucher une case pose un pion', () async {
    final controller = await newController(GameVariant.three);
    expect(controller.isPlacementPhase, isTrue);

    controller.onCellTap(const Position(1, 1));
    expect(controller.movesPlayed, 1);
    expect(controller.state.turn, Player.black);

    controller.onCellTap(const Position(1, 1)); // occupée
    expect(controller.notice, MoveSelection.occupiedMessage);
    expect(controller.movesPlayed, 1);
  });

  test('le contrôleur se présente au plateau comme un BoardDriver', () async {
    final controller = await newController(GameVariant.five);
    final BoardDriver driver = controller;
    expect(driver.bottomSide, Player.white);
    expect(driver.board.count(Player.white), 12);
    expect(driver.mustCapture, isFalse);
    expect(driver.movableOrigins, isNotEmpty);
  });

  test('contre l’ordinateur en noirs, le plateau a les noirs en bas', () async {
    final controller = await newController(
      GameVariant.five,
      config: const GameConfig(
        variant: GameVariant.five,
        mode: OpponentMode.computer,
        humanSide: Player.black,
      ),
    );
    final BoardDriver driver = controller;
    expect(driver.bottomSide, Player.black);
  });
}
