import 'package:damier/app/theme/app_theme.dart';
import 'package:damier/core/variants/variant.dart';
import 'package:damier/features/rules/rules_content.dart';
import 'package:damier/shared/widgets/segmented_choice.dart';
import 'package:flutter/material.dart';

class RulesScreen extends StatefulWidget {
  const RulesScreen({super.key});

  @override
  State<RulesScreen> createState() => _RulesScreenState();
}

class _RulesScreenState extends State<RulesScreen> {
  GameVariant _variant = GameVariant.five;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Text('Règles', style: AppText.display.copyWith(fontSize: 36)),
          const SizedBox(height: 4),
          const Text(
            'Ces règles sont celles du moteur : ce qui est écrit ici est ce qui est appliqué.',
            style: AppText.caption,
          ),
          const SizedBox(height: 18),
          SegmentedChoice<GameVariant>(
            values: GameVariant.values,
            selected: _variant,
            labelOf: (v) => v.title,
            onChanged: (v) => setState(() => _variant = v),
          ),
          const SizedBox(height: 16),
          RulesContent(variant: _variant),
        ],
      ),
    );
  }
}
