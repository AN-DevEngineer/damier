import 'package:damier/app/theme/app_theme.dart';
import 'package:damier/app/theme/board_themes.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/features/game/game_config.dart';
import 'package:damier/features/game/game_controller.dart';
import 'package:damier/features/game/widgets/board_view.dart';
import 'package:damier/features/game/widgets/player_banner.dart';
import 'package:damier/features/game/widgets/result_dialog.dart';
import 'package:damier/features/rules/rules_content.dart';
import 'package:damier/services/app_services.dart';
import 'package:damier/shared/widgets/app_buttons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.config});

  final GameConfig config;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  GameController? _controller;
  bool _dialogShown = false;

  GameController get controller => _controller!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller == null) {
      final c = GameController(
        config: widget.config,
        services: AppScope.of(context),
      );
      c.addListener(_onChange);
      _controller = c;
      c.start();
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_onChange);
    _controller?.dispose();
    super.dispose();
  }

  void _onChange() {
    final c = controller;
    if (c.isOver && !_dialogShown) {
      _dialogShown = true;
      // On laisse l'animation du dernier coup se terminer.
      Future<void>.delayed(const Duration(milliseconds: 1000), () {
        if (mounted && controller.isOver) _showResult();
      });
    }
    if (!c.isOver) _dialogShown = false;
  }

  void _showResult() {
    final result = controller.result;
    if (result == null) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => ResultDialog(
        result: result,
        config: widget.config,
        onReplay: () {
          Navigator.of(dialogContext).pop();
          controller.restart();
        },
        onQuit: () {
          Navigator.of(dialogContext).pop();
          if (mounted) context.pop();
        },
      ),
    );
  }

  Future<void> _confirmRestart() async {
    if (controller.movesPlayed == 0 || controller.isOver) {
      controller.restart();
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Recommencer ?'),
        content: const Text('La partie en cours sera perdue.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Recommencer'),
          ),
        ],
      ),
    );
    if (ok == true) controller.restart();
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final config = widget.config;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: services.settings,
          builder: (context, _) {
            final theme = BoardTheme.byId(services.settings.boardThemeId);
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: Column(
                children: [
                  _TopBar(config: config),
                  const SizedBox(height: 8),
                  _banner(config.bottomSide.opponent, theme),
                  const SizedBox(height: 14),
                  Expanded(
                    child: BoardView(
                      controller: controller,
                      theme: theme,
                      showHints: services.settings.showHints,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _banner(config.bottomSide, theme),
                  const SizedBox(height: 10),
                  _StatusLine(controller: controller),
                  const SizedBox(height: 10),
                  _Actions(
                    controller: controller,
                    onRestart: _confirmRestart,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _banner(Player player, BoardTheme theme) {
    final config = widget.config;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final board = controller.board;
        final isAi =
            config.mode == OpponentMode.computer && player != config.humanSide;

        String name;
        String subtitle;
        if (config.mode == OpponentMode.friend) {
          name = player.label;
          subtitle = 'Joueur';
        } else if (isAi) {
          name = 'Ordinateur';
          subtitle = 'Niveau ${config.level.label.toLowerCase()}';
        } else {
          name = 'Vous';
          subtitle = player.label;
        }

        String? note;
        if (controller.isPlacementPhase) {
          final left = 3 - board.count(player);
          note = left > 0 ? '$left à poser' : 'posés';
        }

        return PlayerBanner(
          player: player,
          name: name,
          subtitle: subtitle,
          pieces: board.count(player),
          kings: board.countKings(player),
          active: !controller.isOver && controller.state.turn == player,
          thinking: isAi && controller.aiThinking,
          theme: theme,
          note: note,
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.config});

  final GameConfig config;

  @override
  Widget build(BuildContext context) {
    final subtitle = config.mode == OpponentMode.computer
        ? 'Contre l\'ordinateur, niveau ${config.level.label.toLowerCase()}'
        : 'À deux, sur le même écran';
    return Row(
      children: [
        IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Retour',
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(config.variant.title, style: AppText.title),
              Text(subtitle, style: AppText.caption),
            ],
          ),
        ),
        IconButton(
          onPressed: () => showRulesSheet(context, config.variant),
          icon: const Icon(Icons.help_outline_rounded),
          tooltip: 'Règles',
        ),
      ],
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final warning = controller.notice != null ||
            (controller.mustCapture && controller.isHumanTurn);
        final text = _text();
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: Text(
            text,
            key: ValueKey(text),
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(
              fontWeight: FontWeight.w700,
              color: warning ? AppColors.ember : AppColors.ivory,
            ),
          ),
        );
      },
    );
  }

  String _text() {
    final c = controller;
    final config = c.config;
    if (c.isOver) return 'Partie terminée';
    if (c.notice != null) return c.notice!;
    if (c.aiThinking) return 'L\'ordinateur réfléchit…';
    if (c.isMidChain) return 'Continuez la rafle';
    if (c.isPlacementPhase) {
      return config.mode == OpponentMode.friend
          ? '${c.state.turn.label} : posez un pion'
          : 'Posez un pion';
    }
    if (c.mustCapture) return 'Prise obligatoire';
    return config.mode == OpponentMode.friend
        ? 'Aux ${c.state.turn.label.toLowerCase()} de jouer'
        : 'À vous de jouer';
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.controller, required this.onRestart});

  final GameController controller;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Row(
          children: [
            Expanded(
              child: QuietButton(
                label: 'Annuler',
                icon: Icons.undo_rounded,
                onPressed: controller.canUndo ? controller.undo : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: QuietButton(
                label: 'Recommencer',
                icon: Icons.refresh_rounded,
                onPressed: onRestart,
              ),
            ),
          ],
        );
      },
    );
  }
}
