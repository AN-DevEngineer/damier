import 'package:damier/app/theme/app_theme.dart';
import 'package:damier/app/theme/board_themes.dart';
import 'package:damier/core/variants/variant.dart';
import 'package:damier/features/game/widgets/mini_board.dart';
import 'package:damier/services/app_services.dart';
import 'package:damier/services/stats_service.dart';
import 'package:damier/shared/widgets/surface_card.dart';
import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    return SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge([services.settings, services.stats]),
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              Text('Profil', style: AppText.display.copyWith(fontSize: 36)),
              const SizedBox(height: 20),
              const Text('Statistiques', style: AppText.title),
              const SizedBox(height: 10),
              for (final v in GameVariant.values) ...[
                _StatsCard(variant: v, stats: services.stats),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 14),
              const Text('Plateau', style: AppText.title),
              const SizedBox(height: 10),
              _ThemePicker(services: services),
              const SizedBox(height: 18),
              const Text('Réglages', style: AppText.title),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Aides visuelles'),
                subtitle: const Text(
                  'Dernier coup, pions qui doivent prendre',
                  style: AppText.caption,
                ),
                value: services.settings.showHints,
                onChanged: services.settings.setShowHints,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Vibrations'),
                value: services.settings.haptics,
                onChanged: services.settings.setHaptics,
              ),
              const SizedBox(height: 14),
              TextButton.icon(
                onPressed: () => _confirmReset(context, services),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Effacer les statistiques'),
                style: TextButton.styleFrom(foregroundColor: AppColors.ember),
              ),
              services.ads.banner(context),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, AppServices services) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Effacer les statistiques ?'),
        content: const Text('Cette action est définitive.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Effacer'),
          ),
        ],
      ),
    );
    if (ok == true) await services.stats.reset();
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.variant, required this.stats});

  final GameVariant variant;
  final StatsService stats;

  @override
  Widget build(BuildContext context) {
    final wins = stats.vsComputer(variant, Outcome.win);
    final losses = stats.vsComputer(variant, Outcome.loss);
    final draws = stats.vsComputer(variant, Outcome.draw);
    final friends = stats.friendGames(variant);
    final total = stats.totalGames(variant);

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(variant.title, style: AppText.title)),
              Text(
                '$total ${total > 1 ? 'parties' : 'partie'}',
                style: AppText.caption,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Figure(label: 'Victoires', value: wins, color: AppColors.moss),
              _Figure(label: 'Défaites', value: losses, color: AppColors.ember),
              _Figure(label: 'Nulles', value: draws, color: AppColors.ivoryDim),
              _Figure(label: 'À deux', value: friends, color: AppColors.amber),
            ],
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, required this.color});

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$value', style: AppText.display.copyWith(fontSize: 28, color: color)),
          const SizedBox(height: 2),
          Text(label, style: AppText.caption),
        ],
      ),
    );
  }
}

class _ThemePicker extends StatelessWidget {
  const _ThemePicker({required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    final board = GameVariant.five.previewBoard;
    return Row(
      children: [
        for (final theme in BoardTheme.all)
          Expanded(
            child: GestureDetector(
              onTap: () => services.settings.setBoardTheme(theme.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: services.settings.boardThemeId == theme.id
                              ? AppColors.amber
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: LayoutBuilder(
                        builder: (context, c) => MiniBoard(
                          board: board,
                          theme: theme,
                          side: c.maxWidth,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(theme.name, style: AppText.caption),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
