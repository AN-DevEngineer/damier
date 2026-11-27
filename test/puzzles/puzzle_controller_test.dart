import 'package:damier/core/engine/player.dart';
import 'package:damier/core/puzzles/notation.dart';
import 'package:damier/core/puzzles/puzzle.dart';
import 'package:damier/core/puzzles/puzzle_catalog.dart';
import 'package:damier/core/puzzles/puzzle_controller.dart';
import 'package:damier/services/app_services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppServices> newServices() async {
  SharedPreferences.setMockInitialValues({});
  final services = await AppServices.load();
  services.settings.setHaptics(false); // aucun appel à la plateforme
  return services;
}

/// Contrôleur à rythme instantané : les coups automatiques passent par la
/// boucle d'événements, que `pumpEventQueue()` fait avancer.
PuzzleController newController(Puzzle puzzle, AppServices services) {
  final controller = PuzzleController(
    puzzle: puzzle,
    services: services,
    stepDelay: Duration.zero,
  );
  addTearDown(controller.dispose);
  return controller;
}

void tap(PuzzleController c, String square) =>
    c.onCellTap(Notation.square(square));

void main() {
  test('A : l’amorce est rejouée, puis la main passe au joueur', () async {
    final c = newController(PuzzleCatalog.silentFault, await newServices());
    expect(c.phase, PuzzlePhase.intro);
    expect(c.bottomSide, Player.black);

    c.start();
    tap(c, 'c4'); // ignoré pendant l'amorce
    expect(c.origin, isNull);

    await pumpEventQueue();
    expect(c.phase, PuzzlePhase.playing);
    expect(Notation.moveName(c.lastMove!), 'b2-a2');
    expect(c.animation, isNotNull);
  });

  test('B : sans amorce, le joueur peut jouer tout de suite', () async {
    final c = newController(PuzzleCatalog.provocation, await newServices());
    c.start();
    expect(c.phase, PuzzlePhase.playing);
    expect(c.bottomSide, Player.white);
    expect(c.lastMove, isNull);
  });

  test('A : la bonne suite de coups résout le puzzle, sans aide', () async {
    final services = await newServices();
    final c = newController(PuzzleCatalog.silentFault, services);
    c.start();
    await pumpEventQueue();

    tap(c, 'c4');
    expect(c.origin, Notation.square('c4'));
    tap(c, 'b4'); // la clé
    expect(c.phase, PuzzlePhase.opponent);
    await pumpEventQueue(); // réponse forcée des blancs : a2xa4xc4
    expect(c.phase, PuzzlePhase.playing);

    for (final square in ['c5', 'c3', 'c1', 'e1', 'e4']) {
      tap(c, square); // la rafle, case par case
    }
    expect(c.phase, PuzzlePhase.solved);
    expect(c.solvedClean, isTrue);
    expect(services.puzzles.isSolved('dominer-001'), isTrue);
    expect(services.puzzles.recordOf('dominer-001').solvedClean, isTrue);
  });

  test('un coup faux est refusé, compté, et la position ne change pas', () async {
    final c = newController(PuzzleCatalog.silentFault, await newServices());
    c.start();
    await pumpEventQueue();

    tap(c, 'c4');
    tap(c, 'c3'); // légal, mais ce n'est pas la solution
    expect(c.wrongMoves, 1);
    expect(c.notice, PuzzleController.wrongMoveMessage);
    expect(c.phase, PuzzlePhase.playing);
    expect(c.origin, isNull);
    expect(c.board.at(Notation.square('c4')), isNotNull);
    expect(c.board.at(Notation.square('c3')), isNull);
  });

  test('l’indice : d’abord le pion, puis la destination', () async {
    final c = newController(PuzzleCatalog.silentFault, await newServices());
    c.start();
    await pumpEventQueue();

    c.hint();
    expect(c.hintLevel, 1);
    expect(c.origin, Notation.square('c4'));
    expect(c.targets.any((t) => t.isHint), isFalse);

    c.hint();
    expect(c.hintLevel, 2);
    final hinted = c.targets.where((t) => t.isHint).map((t) => t.position);
    expect(hinted, [Notation.square('b4')]);

    c.hint(); // plus d'indice : on renvoie vers « Solution »
    expect(c.hintsUsed, 2);
    expect(c.notice, PuzzleController.useSolutionMessage);
  });

  test('un puzzle résolu avec indice n’est pas « sans aide »', () async {
    final services = await newServices();
    final c = newController(PuzzleCatalog.silentFault, services);
    c.start();
    await pumpEventQueue();
    c.hint();
    tap(c, 'b4'); // la pièce c4 est déjà sélectionnée par l'indice
    await pumpEventQueue();
    for (final square in ['c5', 'c3', 'c1', 'e1', 'e4']) {
      tap(c, square);
    }
    expect(c.phase, PuzzlePhase.solved);
    expect(c.solvedClean, isFalse);
    expect(services.puzzles.recordOf('dominer-001').hints, 1);
    expect(services.puzzles.recordOf('dominer-001').solvedClean, isFalse);
  });

  test('« Solution » rejoue la ligne, sans compter comme une réussite', () async {
    final services = await newServices();
    final c = newController(PuzzleCatalog.silentFault, services);
    c.start();
    await pumpEventQueue();

    c.showSolution();
    expect(c.phase, PuzzlePhase.revealing);
    await pumpEventQueue();
    expect(c.phase, PuzzlePhase.revealed);
    expect(c.board.count(Player.black), 4);
    expect(c.board.count(Player.white), 2);
    expect(services.puzzles.isSolved('dominer-001'), isFalse);
    expect(services.puzzles.recordOf('dominer-001').solutionViewed, isTrue);
  });

  test('reprendre revient au départ du joueur et garde le compte d’erreurs', () async {
    final c = newController(PuzzleCatalog.silentFault, await newServices());
    c.start();
    await pumpEventQueue();
    tap(c, 'c4');
    tap(c, 'c3'); // coup faux
    c.restart();

    expect(c.phase, PuzzlePhase.playing);
    expect(c.wrongMoves, 1);
    expect(c.animation, isNull);
    expect(c.origin, isNull);
    expect(Notation.moveName(c.lastMove!), 'b2-a2');
  });

  test('C : le second ordre des sacrifices est aussi accepté', () async {
    final services = await newServices();
    final c = newController(PuzzleCatalog.lastPawn, services);
    c.start();
    await pumpEventQueue();
    expect(c.bottomSide, Player.white);

    for (final step in [
      ['b2', 'b3'], // 1er sacrifice
      ['e3', 'd3'], // 2e sacrifice
      ['c3', 'c4'], // 3e sacrifice
    ]) {
      tap(c, step[0]);
      tap(c, step[1]);
      await pumpEventQueue(); // réponse forcée des noirs
      expect(c.phase, PuzzlePhase.playing);
    }

    // Il ne reste qu'un pion blanc : la règle du dernier pion en fait une dame.
    expect(c.board.count(Player.white), 1);
    for (final square in ['c4', 'c2', 'a2', 'a4']) {
      tap(c, square);
    }
    expect(c.phase, PuzzlePhase.solved);
    expect(services.puzzles.isSolved('gagner-001'), isTrue);
  });
}
