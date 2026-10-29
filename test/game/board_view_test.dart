import 'package:damier/app/theme/board_themes.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/variants/variant.dart';
import 'package:damier/features/game/board_driver.dart';
import 'package:damier/features/game/game_config.dart';
import 'package:damier/features/game/game_controller.dart';
import 'package:damier/features/game/widgets/board_frame.dart';
import 'package:damier/features/game/widgets/board_view.dart';
import 'package:damier/services/app_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('le plateau joue un coup par l’interface BoardDriver', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final loaded = await tester.runAsync(AppServices.load);
    final services = loaded!;
    services.settings.setHaptics(false);
    final controller = GameController(
      config: const GameConfig(
        variant: GameVariant.five,
        mode: OpponentMode.friend,
      ),
      services: services,
    );
    addTearDown(controller.dispose);
    final BoardDriver driver = controller;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 400,
              height: 400,
              child: BoardView(
                driver: driver,
                theme: BoardTheme.noyer,
                showHints: true,
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(BoardView), findsOneWidget);

    // Centre d'une case du modèle, en tenant compte de la rotation de 180°
    // (les blancs sont en bas) : ligne et colonne d'écran = 4 - ligne/colonne.
    final frame = tester.getRect(find.byType(BoardFrame));
    final pad = frame.width * 0.04;
    final cell = (frame.width - 2 * pad) / 5;
    Offset centerOf(int row, int col) => Offset(
          frame.left + pad + (4 - col) * cell + cell / 2,
          frame.top + pad + (4 - row) * cell + cell / 2,
        );

    await tester.tapAt(centerOf(1, 2)); // le pion blanc (1,2)
    await tester.pump();
    expect(controller.origin, isNotNull);

    await tester.tapAt(centerOf(2, 2)); // sa case d'arrivée
    await tester.pumpAndSettle();
    expect(controller.movesPlayed, 1);
    expect(controller.state.turn, Player.black);
  });
}
