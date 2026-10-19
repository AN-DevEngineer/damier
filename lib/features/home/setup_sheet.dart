import 'package:damier/app/theme/app_theme.dart';
import 'package:damier/core/ai/ai_level.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/variants/variant.dart';
import 'package:damier/features/game/game_config.dart';
import 'package:damier/shared/widgets/app_buttons.dart';
import 'package:damier/shared/widgets/segmented_choice.dart';
import 'package:flutter/material.dart';

/// Feuille de réglages avant la partie. Renvoie la config choisie (ou null).
Future<GameConfig?> showSetupSheet(BuildContext context, GameVariant variant) {
  return showModalBottomSheet<GameConfig>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (context) => _SetupSheet(variant: variant),
  );
}

class _SetupSheet extends StatefulWidget {
  const _SetupSheet({required this.variant});

  final GameVariant variant;

  @override
  State<_SetupSheet> createState() => _SetupSheetState();
}

class _SetupSheetState extends State<_SetupSheet> {
  OpponentMode _mode = OpponentMode.computer;
  AiLevel _level = AiLevel.medium;
  Player _side = Player.white;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewPadding.bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.variant.title, style: AppText.display.copyWith(fontSize: 30)),
          const SizedBox(height: 4),
          Text(widget.variant.tagline, style: AppText.caption),
          const SizedBox(height: 22),
          const _Label('Adversaire'),
          SegmentedChoice<OpponentMode>(
            values: OpponentMode.values,
            selected: _mode,
            labelOf: (m) => m == OpponentMode.computer ? 'Ordinateur' : 'Un ami',
            onChanged: (m) => setState(() => _mode = m),
          ),
          if (_mode == OpponentMode.computer) ...[
            const SizedBox(height: 18),
            const _Label('Niveau'),
            SegmentedChoice<AiLevel>(
              values: AiLevel.values,
              selected: _level,
              labelOf: (l) => l.label,
              onChanged: (l) => setState(() => _level = l),
            ),
            const SizedBox(height: 8),
            Text(_level.description, style: AppText.caption),
            const SizedBox(height: 18),
            const _Label('Vous jouez'),
            SegmentedChoice<Player>(
              values: Player.values,
              selected: _side,
              labelOf: (p) => p.label,
              onChanged: (p) => setState(() => _side = p),
            ),
            const SizedBox(height: 8),
            const Text('Les blancs commencent.', style: AppText.caption),
          ] else ...[
            const SizedBox(height: 10),
            const Text(
              'Passez le téléphone après chaque coup. Les blancs commencent.',
              style: AppText.caption,
            ),
          ],
          const SizedBox(height: 26),
          PrimaryButton(
            label: 'Commencer la partie',
            icon: Icons.play_arrow_rounded,
            onPressed: () => Navigator.of(context).pop(
              GameConfig(
                variant: widget.variant,
                mode: _mode,
                humanSide: _side,
                level: _level,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: AppText.title.copyWith(fontSize: 15)),
      );
}
