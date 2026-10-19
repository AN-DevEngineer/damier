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
  ],
);
