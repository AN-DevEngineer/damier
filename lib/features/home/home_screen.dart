import 'dart:math' as math;

import 'package:damier/app/theme/app_theme.dart';
import 'package:damier/app/theme/board_themes.dart';
import 'package:damier/core/puzzles/puzzle_catalog.dart';
import 'package:damier/core/variants/variant.dart';
import 'package:damier/features/game/game_config.dart';
import 'package:damier/features/game/widgets/mini_board.dart';
import 'package:damier/features/home/setup_sheet.dart';
import 'package:damier/services/app_services.dart';
import 'package:damier/shared/widgets/surface_card.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GameConfig? _saved;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _saved = AppScope.of(context).storage.load();
    }
  }

  Future<void> _play(GameConfig config) async {
    await context.push<void>('/game', extra: config);
    if (mounted) {
      setState(() => _saved = AppScope.of(context).storage.load());
    }
  }

  Future<void> _choose(GameVariant variant) async {
    final config = await showSetupSheet(context, variant);
    if (config != null && mounted) _play(config);
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    return SafeArea(
      child: ListenableBuilder(
        listenable: services.settings,
        builder: (context, _) {
          final theme = BoardTheme.byId(services.settings.boardThemeId);
          final width = MediaQuery.of(context).size.width;
          final heroSide = math.min(width - 72, 300.0);

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
            children: [
              Text('Damier', style: AppText.display.copyWith(fontSize: 44)),
              const SizedBox(height: 6),
              const Text(
                'Prise obligatoire. Vous choisissez laquelle.',
                style: AppText.caption,
              ),
              const SizedBox(height: 24),
              Center(
                child: MiniBoard(
                  board: GameVariant.five.previewBoard,
                  theme: theme,
                  side: heroSide,
                ),
              ),
              const SizedBox(height: 28),
              if (_saved != null) ...[
                _ResumeCard(config: _saved!, onTap: () => _play(_saved!)),
                const SizedBox(height: 12),
              ],
              for (final variant in GameVariant.values) ...[
                _VariantCard(
                  variant: variant,
                  theme: theme,
                  onTap: () => _choose(variant),
                ),
                const SizedBox(height: 12),
              ],
              ListenableBuilder(
                listenable: services.puzzles,
                builder: (context, _) => _PuzzlesCard(
                  solved: PuzzleCatalog.all
                      .where((p) => services.puzzles.isSolved(p.id))
                      .length,
                  total: PuzzleCatalog.all.length,
                  onTap: () => context.push<void>('/puzzles'),
                ),
              ),
              const SizedBox(height: 20),
              services.ads.banner(context),
            ],
          );
        },
      ),
    );
  }
}

class _VariantCard extends StatelessWidget {
  const _VariantCard({
    required this.variant,
    required this.theme,
    required this.onTap,
  });

  final GameVariant variant;
  final BoardTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final board = variant.previewBoard;
    return SurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          MiniBoard(board: board, theme: theme, side: 74),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(variant.title, style: AppText.title),
                const SizedBox(height: 3),
                Text(variant.tagline, style: AppText.caption),
                const SizedBox(height: 6),
                Text(
                  variant.duration,
                  style: AppText.caption.copyWith(color: AppColors.amber),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.ivoryDim),
        ],
      ),
    );
  }
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.config, required this.onTap});

  final GameConfig config;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final opponent = config.mode == OpponentMode.computer
        ? 'contre l\'ordinateur'
        : 'à deux';
    return SurfaceCard(
      onTap: onTap,
      highlighted: true,
      child: Row(
        children: [
          const Icon(Icons.play_circle_fill_rounded,
              color: AppColors.amber, size: 34),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Reprendre la partie', style: AppText.title),
                const SizedBox(height: 2),
                Text(
                  '${config.variant.title}, $opponent, '
                  '${config.initialMoves.length} coups joués',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PuzzlesCard extends StatelessWidget {
  const _PuzzlesCard({
    required this.solved,
    required this.total,
    required this.onTap,
  });

  final int solved;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      onTap: onTap,
      child: Row(
        children: [
          const Icon(Icons.extension_rounded, color: AppColors.amber, size: 34),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Défis', style: AppText.title),
                const SizedBox(height: 2),
                Text(
                  'Trouvez la combinaison, $solved sur $total réussis',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.ivoryDim),
        ],
      ),
    );
  }
}