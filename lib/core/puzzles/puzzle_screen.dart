import 'package:damier/app/theme/app_theme.dart';
import 'package:damier/app/theme/board_themes.dart';
import 'package:damier/core/puzzles/puzzle.dart';
import 'package:damier/core/puzzles/puzzle_catalog.dart';
import 'package:damier/core/puzzles/puzzle_controller.dart';
import 'package:damier/features/game/widgets/board_view.dart';
import 'package:damier/services/app_services.dart';
import 'package:damier/shared/widgets/app_buttons.dart';
import 'package:damier/shared/widgets/surface_card.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Un puzzle : le plateau (camp du joueur en bas), l'objectif, l'état, les
/// boutons Indice / Solution / Recommencer, puis l'idée de l'expert.
class PuzzleScreen extends StatefulWidget {
  const PuzzleScreen({super.key, required this.puzzle});

  final Puzzle puzzle;

  @override
  State<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends State<PuzzleScreen> {
  PuzzleController? _controller;

  PuzzleController get controller => _controller!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller == null) {
      final c = PuzzleController(
        puzzle: widget.puzzle,
        services: AppScope.of(context),
      );
      _controller = c;
      c.start();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Puzzle? get _nextPuzzle {
    final all = PuzzleCatalog.all;
    final index = all.indexWhere((p) => p.id == widget.puzzle.id);
    if (index < 0 || index + 1 >= all.length) return null;
    return all[index + 1];
  }

  void _goNext() {
    final next = _nextPuzzle;
    if (next == null) {
      context.pop();
    } else {
      context.pushReplacement('/puzzle', extra: next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final puzzle = widget.puzzle;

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
                  _TopBar(puzzle: puzzle),
                  const SizedBox(height: 8),
                  _GoalCard(puzzle: puzzle),
                  const SizedBox(height: 14),
                  Expanded(
                    child: BoardView(
                      driver: controller,
                      theme: theme,
                      showHints: services.settings.showHints,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListenableBuilder(
                    listenable: controller,
                    builder: (context, _) => _Bottom(
                      controller: controller,
                      puzzle: puzzle,
                      hasNext: _nextPuzzle != null,
                      onNext: _goNext,
                      onList: () => context.pop(),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.puzzle});

  final Puzzle puzzle;

  @override
  Widget build(BuildContext context) {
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
              Text(puzzle.title, style: AppText.title),
              Text(
                '${puzzle.category.label}, ${puzzle.difficulty.label.toLowerCase()}',
                style: AppText.caption,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.puzzle});

  final Puzzle puzzle;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.flag_rounded, color: AppColors.amber, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vous jouez les ${puzzle.playerSide.label.toLowerCase()}',
                  style: AppText.caption,
                ),
                const SizedBox(height: 2),
                Text(
                  puzzle.goal.description,
                  style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bottom extends StatelessWidget {
  const _Bottom({
    required this.controller,
    required this.puzzle,
    required this.hasNext,
    required this.onNext,
    required this.onList,
  });

  final PuzzleController controller;
  final Puzzle puzzle;
  final bool hasNext;
  final VoidCallback onNext;
  final VoidCallback onList;

  String _status() {
    final c = controller;
    switch (c.phase) {
      case PuzzlePhase.intro:
        return 'Regardez le coup joué…';
      case PuzzlePhase.opponent:
        return 'L’adversaire répond…';
      case PuzzlePhase.revealing:
        return 'Voici la solution…';
      case PuzzlePhase.solved:
        return 'Puzzle réussi !';
      case PuzzlePhase.revealed:
        return 'Solution affichée';
      case PuzzlePhase.playing:
        if (c.notice != null) return c.notice!;
        if (c.isMidChain) return 'Continuez la rafle';
        if (c.mustCapture) return 'Prise obligatoire';
        return 'À vous de jouer';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final text = _status();
    final warning = c.phase == PuzzlePhase.playing &&
        (c.notice != null || c.isMidChain || c.mustCapture);
    final color = c.phase == PuzzlePhase.solved
        ? AppColors.moss
        : (warning ? AppColors.ember : AppColors.ivory);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: Text(
            text,
            key: ValueKey(text),
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (c.isFinished)
          _FinishPanel(
            controller: c,
            puzzle: puzzle,
            hasNext: hasNext,
            onNext: onNext,
            onList: onList,
          )
        else
          _Actions(controller: c),
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.controller});

  final PuzzleController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final canHint = c.phase == PuzzlePhase.playing;
    final canSolve =
        c.phase == PuzzlePhase.playing || c.phase == PuzzlePhase.opponent;
    final canRestart =
        c.phase != PuzzlePhase.intro && c.phase != PuzzlePhase.revealing;
    return Row(
      children: [
        Expanded(
          child: QuietButton(
            label: c.hintLevel > 0 ? 'Indice ${c.hintLevel}/2' : 'Indice',
            icon: Icons.lightbulb_outline_rounded,
            onPressed: canHint ? c.hint : null,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: QuietButton(
            label: 'Solution',
            icon: Icons.visibility_outlined,
            onPressed: canSolve ? c.showSolution : null,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: QuietButton(
            label: 'Reprendre',
            icon: Icons.refresh_rounded,
            onPressed: canRestart ? c.restart : null,
          ),
        ),
      ],
    );
  }
}

class _FinishPanel extends StatelessWidget {
  const _FinishPanel({
    required this.controller,
    required this.puzzle,
    required this.hasNext,
    required this.onNext,
    required this.onList,
  });

  final PuzzleController controller;
  final Puzzle puzzle;
  final bool hasNext;
  final VoidCallback onNext;
  final VoidCallback onList;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final solved = c.phase == PuzzlePhase.solved;
    return SurfaceCard(
      highlighted: solved,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  solved ? 'Bien joué !' : 'La solution',
                  style: AppText.title,
                ),
              ),
              if (solved && c.solvedClean) const _Badge('Sans aide'),
            ],
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 130),
            child: SingleChildScrollView(
              child: Text(
                puzzle.idea,
                style: AppText.body.copyWith(color: AppColors.ivoryDim),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: QuietButton(
                  label: 'Reprendre',
                  icon: Icons.refresh_rounded,
                  onPressed: c.restart,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: hasNext
                    ? PrimaryButton(
                        label: 'Suivant',
                        icon: Icons.arrow_forward_rounded,
                        onPressed: onNext,
                      )
                    : QuietButton(label: 'Retour', onPressed: onList),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.amber.withAlpha(40),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.amber,
        ),
      ),
    );
  }
}
