import 'package:damier/core/puzzles/puzzle.dart';
import 'package:damier/core/puzzles/puzzle_screen.dart';
import 'package:damier/core/puzzles/puzzles_screen.dart';
import 'package:damier/features/game/game_config.dart';
import 'package:damier/features/game/game_screen.dart';
import 'package:damier/features/home/main_shell.dart';
import 'package:go_router/go_router.dart';

final GoRouter appRouter = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const MainShell()),
    GoRoute(
      path: '/game',
      // Sans config (ex. rechargement à chaud), on retourne à l'accueil.
      redirect: (context, state) => state.extra is GameConfig ? null : '/',
      builder: (context, state) =>
          GameScreen(config: state.extra! as GameConfig),
    ),
    GoRoute(
      path: '/puzzles',
      builder: (context, state) => const PuzzlesScreen(),
    ),
    GoRoute(
      path: '/puzzle',
      // Sans puzzle (ex. rechargement à chaud), on retourne à la liste.
      redirect: (context, state) => state.extra is Puzzle ? null : '/puzzles',
      builder: (context, state) =>
          PuzzleScreen(puzzle: state.extra! as Puzzle),
    ),
  ],
);