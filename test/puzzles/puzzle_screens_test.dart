import 'package:damier/core/puzzles/puzzle_catalog.dart';
import 'package:damier/core/puzzles/puzzle_screen.dart';
import 'package:damier/core/puzzles/puzzles_screen.dart';
import 'package:damier/features/home/home_screen.dart';
import 'package:damier/services/app_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppServices> loadServices(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final loaded = await tester.runAsync(AppServices.load);
  final services = loaded!;
  services.settings.setHaptics(false);
  return services;
}

Widget app(AppServices services, Widget home) =>
    AppScope(services: services, child: MaterialApp(home: home));

void main() {
  testWidgets('la liste des défis affiche les puzzles par catégorie', (tester) async {
    final services = await loadServices(tester);
    await tester.pumpWidget(app(services, const PuzzlesScreen()));

    expect(find.text('Défis'), findsOneWidget);
    expect(find.text('0 sur 3 réussis'), findsOneWidget);
    expect(find.text('Dominer le jeu'), findsOneWidget);
    expect(find.text('Gagner la partie'), findsOneWidget);
    for (final puzzle in PuzzleCatalog.all) {
      expect(find.text(puzzle.title), findsOneWidget, reason: puzzle.id);
    }
  });

  testWidgets('l’écran de puzzle : objectif, amorce, puis « À vous de jouer »', (tester) async {
    final services = await loadServices(tester);
    await tester.pumpWidget(
      app(services, PuzzleScreen(puzzle: PuzzleCatalog.lastPawn)),
    );

    expect(find.text('Gagnez la partie'), findsOneWidget);
    expect(find.text('Vous jouez les blancs'), findsOneWidget);
    expect(find.text('Regardez le coup joué…'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('À vous de jouer'), findsOneWidget);
  });

  testWidgets('« Solution » rejoue la ligne puis affiche l’idée', (tester) async {
    final services = await loadServices(tester);
    await tester.pumpWidget(
      app(services, PuzzleScreen(puzzle: PuzzleCatalog.lastPawn)),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Solution'));
    await tester.pump(const Duration(seconds: 12));
    await tester.pumpAndSettle();

    expect(find.text('La solution'), findsOneWidget);
    expect(find.textContaining('règle maison du dernier pion'), findsOneWidget);
    expect(services.puzzles.isSolved('gagner-001'), isFalse);
  });

  testWidgets('l’accueil propose les défis avec la progression', (tester) async {
    final services = await loadServices(tester);
    await tester.pumpWidget(app(services, const HomeScreen()));

    await tester.scrollUntilVisible(find.text('Défis'), 200);
    expect(find.text('Défis'), findsOneWidget);
    expect(
      find.text('Trouvez la combinaison, 0 sur 3 réussis'),
      findsOneWidget,
    );
  });
}
