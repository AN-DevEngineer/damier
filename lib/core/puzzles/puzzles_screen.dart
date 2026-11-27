import 'package:damier/app/theme/app_theme.dart';
import 'package:damier/core/puzzles/puzzle.dart';
import 'package:damier/core/puzzles/puzzle_catalog.dart';
import 'package:damier/services/app_services.dart';
import 'package:damier/shared/widgets/surface_card.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// La liste des défis, par catégorie. (Version simple : l'onglet complet avec
/// filtres viendra plus tard.)
class PuzzlesScreen extends StatelessWidget {
  const PuzzlesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: services.puzzles,
          builder: (context, _) {
            final total = PuzzleCatalog.all.length;
            final solved = PuzzleCatalog.all
                .where((p) => services.puzzles.isSolved(p.id))
                .length;
            return ListView(
              padding: const EdgeInsets.fromLTRB(12, 4, 20, 28),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    tooltip: 'Retour',
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Défis',
                          style: AppText.display.copyWith(fontSize: 36)),
                      const SizedBox(height: 4),
                      Text('$solved sur $total réussis',
                          style: AppText.caption),
                    ],
                  ),
                ),
                for (final category in PuzzleCategory.values)
                  ..._section(context, services, category),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _section(
    BuildContext context,
    AppServices services,
    PuzzleCategory category,
  ) {
    final puzzles =
        PuzzleCatalog.all.where((p) => p.category == category).toList();
    if (puzzles.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 24, 0, 10),
        child: Text(category.label, style: AppText.title),
      ),
      for (final puzzle in puzzles)
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 10),
          child: _PuzzleCard(puzzle: puzzle, services: services),
        ),
    ];
  }
}

class _PuzzleCard extends StatelessWidget {
  const _PuzzleCard({required this.puzzle, required this.services});

  final Puzzle puzzle;
  final AppServices services;

  @override
  Widget build(BuildContext context) {
    final record = services.puzzles.recordOf(puzzle.id);
    final themes = puzzle.themes.map((t) => t.label.toLowerCase()).join(', ');
    return SurfaceCard(
      onTap: () => context.push<void>('/puzzle', extra: puzzle),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(puzzle.title, style: AppText.title),
                const SizedBox(height: 3),
                Text(
                  '${puzzle.difficulty.label}, $themes',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (record.solvedClean)
            const Icon(Icons.stars_rounded, color: AppColors.amber)
          else if (record.solved)
            const Icon(Icons.check_circle_rounded, color: AppColors.moss)
          else
            const Icon(Icons.chevron_right_rounded, color: AppColors.ivoryDim),
        ],
      ),
    );
  }
}
